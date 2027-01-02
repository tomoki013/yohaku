# App Privacy回答案

この回答はGoogle Mobile Ads 13.13.0とUMP 3.1.0のPrivacy Manifestと、Yohakuの問い合わせ実装を含めた保守的な案です。Archiveから生成したPrivacy Reportおよび提出時点のGoogle開示資料と最終照合してください。

- Data Collection: `Yes`
- Tracking: `Yes`
- Privacy Policy URL: `https://yohaku.tmkch.io/privacy`
- User Privacy Choices URL: `https://yohaku.tmkch.io/privacy`

## データタイプ

| App Store項目 | 用途 | ユーザーにリンク | トラッキング | 出所 |
|---|---|---:|---:|---|
| Name | App Functionality（任意の問い合わせ） | Yes | No | Yohaku Support |
| Email Address | App Functionality（問い合わせ返信） | Yes | No | Yohaku Support |
| Customer Support | App Functionality | Yes | No | Yohaku Support |
| User ID | App Functionality（ランダムなサポートID） | Yes | No | Yohaku Support |
| Coarse Location | Third-Party Advertising / Analytics / Developer Advertising / App Functionality | Yes | No | Google Mobile Ads / UMP |
| Device ID | Third-Party Advertising / Analytics / Developer Advertising | Yes | Yes | Google Mobile Ads |
| Product Interaction | Third-Party Advertising / Analytics / Developer Advertising / App Functionality | Yes | No | Google Mobile Ads / UMP |
| Advertising Data | Third-Party Advertising / Analytics / Developer Advertising | Yes | No | Google Mobile Ads |
| Crash Data | Analytics | No | No | Google Mobile Ads |
| Performance Data | Third-Party Advertising / Analytics / Developer Advertising / App Functionality | No | No | Google Mobile Ads / UMP |
| Other Diagnostic Data | Third-Party Advertising / Analytics / Developer Advertising | No | No | Google Mobile Ads |

ATTを許可した場合だけ、Device IDを他社のアプリやWebサイトをまたぐ広告・測定に使用できます。拒否時もIDFAなしの広告が表示される場合があります。

問い合わせ情報は任意のカスタマーサポート入力としてAppleの任意開示条件に該当する可能性がありますが、初回提出では透明性を優先して開示する案です。

## Privacy Manifestとの関係

- `Yohaku/PrivacyInfo.xcprivacy` にはアプリ自身のコードが集めるデータ（問い合わせ）だけを書く。広告のデータはGoogle Mobile AdsとUMPが同梱するManifestに書かれ、ArchiveのPrivacy Reportで合算される。上の表はその合算に合わせている。App Functionalityの追加分はUMPの申告による。
- アプリのManifestは `NSPrivacyTracking = false` のままにする。`true` にすると `NSPrivacyTrackingDomains` の列挙が必要になり、列挙したドメインへの通信はATTの許可がない間は止まるため、ATT拒否時のIDFAなし広告も止まりうる。Google側のManifestもドメインを宣言していない。
- App Store Connectの回答は、Device IDをトラッキングに使うため `Tracking: Yes` とする。
