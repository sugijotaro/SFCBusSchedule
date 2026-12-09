# SFCBusSchedule

SFCBusScheduleは、慶應義塾大学湘南藤沢キャンパス（SFC）のバス時刻表を簡単に取得できるSwiftライブラリです。

## 機能

- バス時刻表の取得（行き／帰り、平日／土曜日／日曜日）
- 湘南台駅・辻堂駅発着の時刻表に対応
- 臨時ダイヤの自動判定と取得
- Codableに準拠したデータモデル
- 非同期データ取得（async/await）
- エラーハンドリング
- キャッシュ機能

## データソース

このライブラリは、[sugijotaro/sfc-bus-schedule](https://github.com/sugijotaro/sfc-bus-schedule) リポジトリで管理されているJSONデータを使用しています。

バス時刻表の更新や詳細な情報については、上記リポジトリを参照してください。

## インストール

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/sugijotaro/SFCBusSchedule.git", from: "1.1.0")
]
```

## 使用方法

### 日付を指定して時刻表を取得（推奨）
指定した日付の時刻表を取得します。ライブラリが自動で臨時ダイヤの有無を判断し、臨時ダイヤ情報を含んだレスポンスを返します。

```swift
import SFCBusSchedule
import Foundation

func updateSchedule() {
    Task {
        do {
            let stream = SFCBusScheduleAPI.scheduleStream(
                for: Date(), 
                direction: .toSFC
            )

            // ストリームから流れてくるレスポンスをループで受け取る
            for try await response in stream {
                // レスポンスのsourceプロパティでキャッシュかライブデータかを判定
                switch response.source {
                case .cache:
                    print("--- Cache Data Received ---")
                    // まずキャッシュデータでUIを素早く表示
                    self.displaySchedule(response) 
                case .live:
                    print("--- Live Data Received ---")
                    // 次に最新データでUIをリフレッシュ
                    self.displaySchedule(response)
                }
            }
            print("--- Stream Finished ---")

        } catch {
            // ネットワークエラーなどで最新データが取得できなかった場合
            print("Error updating schedule: \(error)")
            // ユーザーにエラーを通知するUI処理
        }
    }
}

func displaySchedule(_ response: BusScheduleResponse) {
    // 臨時ダイヤ情報をチェック
    if let specialInfo = response.specialInfo {
        print("本日は臨時ダイヤです: \(specialInfo.description)")
    }

    // 取得したデータの利用
    for schedule in response.schedules {
        print("\(schedule.time):\(String(format: "%02d", schedule.minute)) \(schedule.name)")
    }
}

// 実行例
// updateSchedule()

```

### 辻堂駅発着の時刻表を取得

`station: .tsujido` を指定すると、辻34・辻35の時刻表を取得します。省略時は従来どおり湘南台駅発着です。辻堂駅発着には臨時ダイヤのデータがないため、日付指定でも通常ダイヤを取得します。

```swift
let stream = SFCBusScheduleAPI.scheduleStream(
    for: Date(),
    direction: .toSFC,
    station: .tsujido
)

for try await response in stream {
    print(response.schedules)
}
```

### 最新の時刻表を一度だけ取得
ウィジェットのように結果が一度だけ欲しい場合は `latestSchedule` を使います。ストリームを最後まで読み、最も新しいレスポンスを返します。ネットワーク取得に失敗しても、キャッシュを受け取っていればそれを返します。

```swift
let response = try await SFCBusScheduleAPI.latestSchedule(
    direction: .fromSFC,
    station: .tsujido
)
let nextBus = response.schedules.upcoming().first
```

### 臨時ダイヤの情報を取得
利用可能な臨時ダイヤのリストを取得できます。

```swift
let specialSchedules = try await SFCBusScheduleAPI.fetchSpecialSchedules()
for info in specialSchedules {
    print("臨時ダイヤ情報: \(info.date) - \(info.description)")
}
```

### 曜日を指定して通常ダイヤを取得（旧来の方法）
臨時ダイヤを考慮せず、特定の曜日の時刻表を取得します。

```swift
// 土曜日のSFC発バス時刻表を取得（非推奨）
let response = try await SFCBusScheduleAPI.fetchSchedule(
    direction: .fromSFC,
    day: .saturday
)
```

### ヘルパーメソッド

#### 出発時刻の計算
各バススケジュールから、特定の日付での出発時刻を計算できます。

```swift
let schedule = // BusScheduleインスタンス
let targetDate = Date() // 対象日
if let departureDate = schedule.departureDate(basedOn: targetDate) {
    print("このバスは \(departureDate) に出発します")
}
```

#### 次の便を絞り込む

```swift
// 出発時刻の早い順に並べ替え
let sorted = response.schedules.sortedByDeparture()

// 指定時刻（省略時は現在時刻）より後に出発する便
let upcoming = response.schedules.upcoming(after: Date())
```

#### 便の属性

```swift
schedule.station          // この便が結ぶ駅（.shonandai / .tsujido）
schedule.sfcBoardingStop  // SFC発の便の乗り場（.rotary = 慶応大学 / .campus = 慶応大学本館前）
schedule.isDirect         // 直行便か
```

`BusDirection` と `BusStation` は `CaseIterable` に準拠しています。

#### サンプルデータ

SwiftUIのプレビューやテスト用に `BusSchedule.sample`（湘25）と `BusSchedule.tsujidoSample`（辻34）を用意しています。
