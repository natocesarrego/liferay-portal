#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

function main {
	local input=$(cat)

	local command

	command=$(jq --raw-output ".tool_input.command // empty" <<< "${input}") || exit 0

	if [[ ${command} != *gh* ]] && [[ ${command} != *git* ]]
	then
		exit 0
	fi

	local repository_dir

	repository_dir=$(git -C "$(dirname "${0}")" rev-parse --show-toplevel) || exit 0

	local working_dir

	working_dir=$(jq --raw-output ".cwd // empty" <<< "${input}") || exit 0

	if [[ -z ${working_dir} ]] ||
	   [[ $(git -C "${working_dir}" rev-parse --show-toplevel 2> /dev/null) != ${repository_dir} ]]
	then
		exit 0
	fi

	local segment

	while IFS= read -r segment
	do
		_check_segment "${segment}" "bash ${repository_dir}/.claude/skills/pr/scripts/wording_gate.sh"
	done < <(_get_code "${command}" | tr ";&|()\`" "\n\n\n\n\n\n")
}

function _check_segment {
	local prefix="^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+|(command|do|else|env|exec|if|nohup|then|time|until|while|!|\{)[[:space:]]+)*([^[:space:]]*/)?"
	local push_exception_pattern="[[:space:]](--delete|--dry-run|--help|-d|-h|-n|:[^[:space:]]+)([[:space:]]|$)"

	if [[ ${1} =~ ${prefix}git([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|-[^[:space:]]+))*[[:space:]]+push([[:space:]]|$) ]] &&
	   [[ ! ${1} =~ ${push_exception_pattern} ]]
	then
		_deny "Push only with ${2} push [--force-with-lease] [--remote <name>], which first checks the message of every commit the push publishes."
	fi

	local help_pattern="[[:space:]](--help|-h)([[:space:]]|$)"

	if [[ ${1} =~ ${prefix}gh[[:space:]]+pr[[:space:]]+create([[:space:]]|$) ]] &&
	   [[ ! ${1} =~ ${help_pattern} ]]
	then
		_deny "Create the pull request only with the pr skill, which checks the title and the body and then runs ${2} create."
	fi

	local edit_text_pattern="[[:space:]](--body|--body-file|--title|-F|-b|-t)([[:space:]=]|$)"

	if [[ ${1} =~ ${prefix}gh[[:space:]]+pr[[:space:]]+edit[[:space:]] ]] &&
	   [[ ${1} =~ ${edit_text_pattern} ]]
	then
		_deny "Change the title or the body of a pull request only with ${2} edit, once the wording check of the pr skill has read the new text."
	fi

	local api_field_pattern="[[:space:]](--field|--input|--raw-field|-F|-f)([[:space:]=]|$)"
	local api_pull_pattern="/pulls(/[0-9]+)?([^/[:alnum:]_-]|$)"

	if [[ ${1} =~ ${prefix}gh[[:space:]]+api[[:space:]] ]] &&
	   [[ ${1} =~ ${api_pull_pattern} ]] &&
	   [[ ${1} =~ ${api_field_pattern} ]]
	then
		_deny "Create a pull request only with the pr skill, and change its title or body only with ${2} edit, since both check the text first."
	fi
}

function _deny {
	echo "${1} The check guards against mistakes, so do not get around it another way." >&2

	exit 2
}

function _get_code {
	local code_lines=()
	local heredoc_pattern="(^|[^<])<<-?[[:space:]]*[\"']?([A-Za-z_][A-Za-z0-9_]*)"
	local line
	local terminator=""

	while IFS= read -r line
	do
		if [[ -z ${terminator} ]]
		then
			code_lines+=("${line}")

			if [[ ${line} =~ ${heredoc_pattern} ]]
			then
				terminator=${BASH_REMATCH[2]}
			fi
		elif [[ ${line} =~ ^[[:space:]]*${terminator}$ ]]
		then
			terminator=""
		fi
	done <<< "${1}"

	local code
	local single_quoted_pattern="^([^\"']*(\"[^\"]*\"[^\"']*)*)'([^']*)'"
	local text=""

	code=$(printf "%s\n" "${code_lines[@]}")

	while [[ ${code} =~ ${single_quoted_pattern} ]]
	do
		local quoted_text=${BASH_REMATCH[3]//[;&|()\`$'\n']/ }

		text+="${BASH_REMATCH[1]}${quoted_text}"

		code=${code:${#BASH_REMATCH[0]}}
	done

	echo "${text}${code}"
}

main