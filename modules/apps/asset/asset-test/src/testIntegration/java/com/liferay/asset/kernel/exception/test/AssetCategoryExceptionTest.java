/**
 * SPDX-FileCopyrightText: (c) 2026 Liferay, Inc. https://liferay.com
 * SPDX-License-Identifier: LGPL-2.1-or-later OR LicenseRef-Liferay-DXP-EULA-2.0.0-2023-06
 */

package com.liferay.asset.kernel.exception.test;

import com.liferay.arquillian.extension.junit.bridge.junit.Arquillian;
import com.liferay.asset.kernel.exception.AssetCategoryException;
import com.liferay.asset.kernel.model.AssetVocabulary;
import com.liferay.asset.kernel.service.AssetVocabularyLocalService;
import com.liferay.petra.string.StringPool;
import com.liferay.portal.kernel.test.rule.AggregateTestRule;
import com.liferay.portal.kernel.test.util.RandomTestUtil;
import com.liferay.portal.kernel.util.LocaleUtil;
import com.liferay.portal.test.rule.Inject;
import com.liferay.portal.test.rule.LiferayIntegrationTestRule;

import org.junit.Assert;
import org.junit.ClassRule;
import org.junit.Rule;
import org.junit.Test;
import org.junit.runner.RunWith;

/**
 * @author Rubens Soares
 */
@RunWith(Arquillian.class)
public class AssetCategoryExceptionTest {

	@ClassRule
	@Rule
	public static final AggregateTestRule aggregateTestRule =
		new LiferayIntegrationTestRule();

	@Test
	public void testGetLocalizedMessage() {
		AssetVocabulary assetVocabulary =
			_assetVocabularyLocalService.createAssetVocabulary(
				RandomTestUtil.nextLong());

		String title = "<b>\"Title\" & 'Title'</b>";

		assetVocabulary.setTitle(title, LocaleUtil.US);

		String escapedTitle =
			"&lt;b&gt;&#34;Title&#34; &amp; &#39;Title&#39;&lt;/b&gt;";

		_testGetLocalizedMessage(
			"Please select at least one category for <em>" + escapedTitle +
				"</em>.",
			assetVocabulary, AssetCategoryException.AT_LEAST_ONE_CATEGORY);
		_testGetLocalizedMessage(
			"You cannot select more than one category for <em>" + escapedTitle +
				"</em>.",
			assetVocabulary, AssetCategoryException.TOO_MANY_CATEGORIES);

		_testGetLocalizedMessage(
			"Please select at least one category for <em></em>.", null,
			AssetCategoryException.AT_LEAST_ONE_CATEGORY);
		_testGetLocalizedMessage(StringPool.BLANK, assetVocabulary, 0);
	}

	private void _testGetLocalizedMessage(
		String expectedMessage, AssetVocabulary assetVocabulary, int type) {

		AssetCategoryException assetCategoryException =
			new AssetCategoryException(assetVocabulary, type);

		Assert.assertEquals(
			expectedMessage,
			assetCategoryException.getLocalizedMessage(LocaleUtil.US));
	}

	@Inject
	private AssetVocabularyLocalService _assetVocabularyLocalService;

}