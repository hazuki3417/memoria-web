# AGENTS.md

## リポジトリの責務

このリポジトリはMemoriaのWebアプリケーションです。Memoriaは以下のリポジトリで構成される一つのプロダクトです。

- `memoria-web`: このNext.jsアプリケーション
- `memoria-api`: Go GraphQL APIと永続化ロジック
- `memoria-design`: プロダクト用語とリポジトリ横断設計
- `memoria-IaC`: AWS CDKによるインフラストラクチャ

プロダクト全体の設計上の正本は`memoria-design`です。資料、リポジトリ内のGraphQLスキーマ、実際のAPI挙動が一致しない場合は差異を報告してください。

## 開発プロセスとFeedback

- MemoriaはGoalを単位とするイテレーション型のアジャイル開発を採用します。正本は`memoria-design/content/development-process.mdx`です。
- 開発頻度が不定期であるため固定期間を設けず、イテレーションIssueへGoal、対象、対象外、Checkpoint、Review、振り返りを記載します。3イテレーション完了後に運用を見直します。
- 機能単位で要求を合意して設計・実装へ進み、すべての要求完了を待つ一括工程にはしません。
- 大規模機能は利用者価値または独立して検証できる境界でPhaseへ分割し、工程別Phase、長期Feature branch、巨大PRを前提にしません。中断時は再開に必要なCheckpointをIssueへ記録します。
- AIは人間の提案へ受動的に同意せず、妥当性、前提、risk、既存設計との矛盾、過剰設計を評価します。
- 懸念がある場合は変更前に指摘し、代替案、trade-off、推奨案を示します。詳細は`memoria-design/content/ai-development.mdx`を参照します。
- 複数の論点は番号を付けて一つずつ扱い、回答後に合意、前提、影響範囲、制限、未決定事項を整理します。

## ブランチ運用とGitHub操作

- ブランチ・commit・PR・mergeの正本は `memoria-design/content/branch-strategy.mdx`、AIの操作許可と標準ワークフローの正本は `memoria-design/content/ai-development.mdx` です。詳細ルールをこのファイルで重複定義しません。
- 作業開始時は `memoria-design/content/context/index.mdx` の情報の優先順位とタスク別参照手順を適用します。branch・commit・PRなどのGitHub変更操作の前には、同文書の「GitHub変更操作の事前確認」を必ず適用します。
- `main`と`develop`への直接pushは禁止です。通常の作業は最新の`develop`から作業ブランチを作り、統合は`develop`へのPRで行います。
- AIによる作業ブランチへのcommitとPR作成は別工程です。PR作成は人間の明示的な指示を受けた場合だけ行います。Draft PRは人間が明示的に指示した場合だけ使用します。
- PRのmerge、Release、本番環境への操作は、別途必要な人間の明示的な承認なしに実行しません。
- 作業の再開時やwrite操作の結果が不明な場合は、GitHubの最新状態を読み取り、重複操作を避けます。変更後は正本を再取得して反映を確認します。

## アプリケーション境界

Application Architectureの正本は `memoria-design/content/system/web/implementation-conventions.mdx` です。目標構成は `src/app`、`src/features`、`src/ui`、`src/infrastructure` をownership boundaryとして使用します。

現在の `src/components`、`src/lib`、`src/providers`、`src/prototypes` はlegacy / migration structureです。既存Codeの参照・段階的移行には利用しますが、新規Application Codeの標準配置先にはしません。新規実装は正本Architectureに従い、意味のownerへ配置します。`src/app`、`src/features`、`src/ui`、`src/infrastructure` は現在の主要ownership boundaryですが、独立したArchitecture責務が実例として成立した場合は正本の合意を経て拡張できます。

- `src/app` はNext.jsのentry、routing、layout等を担当し、Product/Application Logicを蓄積しません。
- Product Capabilityは `src/features` をownerとします。FeatureはURL hierarchyではなく独立したUser Purpose / Use Caseで分け、`src/features` 直下へkebab-caseでflatに配置します。Feature間の直接依存はtype-only importを含め原則として避けます。
- Feature内部はFrontendで把握しやすい責務・変更理由を起点に分類します。主要な公開Component（Feature Entry）は原則Feature直下に配置し、他のUI Componentは責務に応じて同名Directoryへ近接配置できます。Componentごとの専用Directory・Story・Testを一律必須とはしません。Hook・Pure Logicも意味的なownerの近くへ配置し、既存Componentは変更対象から段階的に移行します。`components` / `hooks` / `types` / `utils` 等のcode種別directoryは標準化しません。詳細は`memoria-design/content/system/web/implementation-conventions.mdx`を正本とします。
- Feature rootの `index.ts` をPublic APIとし、外部consumerからFeature内部Fileへのdeep importを行いません。
- Feature非依存のMemoria UI / Pattern実装は `src/ui` が所有します。再利用されるだけではFeature Componentを移動しません。`src/ui/<Component>/index.ts` をPublic APIとします。
- GraphQL Client等の外部Integrationは `src/infrastructure` が所有し、`src/infrastructure/<integration>/index.ts` をPublic APIとします。
- App Routerのroute-local private Componentは `app/.../_components` へ配置できます。`_components` は明示的なApp Router例外であり、technical bucketを一般化しません。
- Codeは再利用性やCode種別ではなく、その意味を所有する対象・責務の近くへ配置します。
- Product FeatureのGraphQL Remote StateはClient Apolloをdefaultとし、Server QueryはServer固有の明確な責務がある場合に利用します。
- ComponentとPure Product/Application LogicへApolloやGenerated GraphQL Typeを漏らしません。
- Reactを必要としない判断、変換、Validation、State Transition、Derived StateはPure TypeScriptを優先します。
- `shared` / `common` や、Code形態だけを表すTop-level `utils` / `lib` / `hooks` / `types` / `constants` / `providers` 等を新しい標準境界として追加しません。
- File / Component sizeに固定行数上限を設けず、独立した責務・contract・Interaction / Test boundaryを基準に分割します。
- Module内部はrelative import、Module外部は `@/` absolute importを基本とし、Architecture Boundaryを越えるimportは各ModuleのPublic APIを経由します。
- サーバー専用の環境変数や認証情報を、Client Componentやブラウザ向けbundleへ含めません。
- 認証済みルートと公開ルートの境界を維持します。

## ドキュメント

- プロダクト設計、画面・コンポーネント設計、横断的な判断の正本は`memoria-design`です。
- このリポジトリにはREADME、実行コマンド、GraphQL operation・fragment・生成設定など、実装に密着した情報を置きます。
- 設計内容をこのリポジトリへ複製せず、正本へのリンクと実装上の参照先だけを記載します。
- AI contextは`memoria-design/content/context/index.mdx`を索引として使用し、タスク固有の要件はIssueへ記録します。
- 資料、クライアントschema、APIの実際の挙動が一致しない場合は差異を報告します。

## ローカル開発環境

標準環境はWindowsホスト、WSL2 Ubuntu、VS Code、Devboxです。Node.js 24を含むDevboxを使用します。共通方針は`memoria-design/content/local-development.mdx`を参照します。

- リポジトリはUbuntu側で開き、npm・Node.jsなどのプロジェクトコマンドはUbuntu上のDevbox内で実行します。
- Windowsホストから直接プロジェクトコマンドを実行しません。
- `node_modules`をOS間でコピーまたは共有せず、npmパッケージは`package.json`とlockfileへ記録します。
- APIとの結合確認では、`memoria-api`を別のWSLターミナルとDevboxで起動し、Windowsのブラウザから`localhost`へアクセスします。

```sh
devbox shell
npm ci
npm run dev:next
```

Storybookは`npm run dev:storybook`で起動します。シークレット、ローカル環境ファイル、Playwrightレポート、build生成物をコミットしません。

### Storybook・画面設計の正本

- **画面・Componentの設計MDXは新規作成しません（例外なし）。** 画面の振る舞い、採用されたVisual / Interaction / Responsive設計と理由は `memoria-design` のScreen Specification、画面固有の関連Design、Design Systemを正本にします。
- Storybookは製品本体と同じReact Componentを用いた画面状態・操作の実行可能な確認環境です。`.stories.tsx`などのStory、Fixture、Adapter、Interaction Test、VRTは引き続き使用し、別のUI実装や設計MDXを作成しません。
- Prototype前は画面の目的・条件・重要状態から設計を開始し、Visual Reviewで採用された配置・操作感などはDesignへ反映します。Componentの初期分割を設計文書やテスト設計の単位として固定しません。
- テスト設計はDesignを参照して期待結果、検証階層、Fixture、外部境界を整理し、実行するStoryやテストコードはWebで管理します。テストから製品仕様を推測して確定しません。
- Storybook関連パッケージを追加・更新する際は、本体とのpeer dependency互換性を確認し、`--force`や`--legacy-peer-deps`で不整合を回避しません。


## 検証

GitHub Actionsは`CI / Quality Gate`により既存のTypecheck・Unit Test・Next.js build・Storybook Interaction・VRTとBiome lintを集約します。必須checkの強制はCIの実行結果と安定性を確認してから有効化します。通常PRでは変更内容に応じて実行し、未知の変更や統合後・Release PRでは全checkを実行します。変更内容に応じてローカルでBiome、TypeScript、Vitest、Next.js build、Storybook build、VRTを実行します。

```sh
npm run check
npm run typecheck
npm run test:unit
npm run build
npm run build:storybook
npm run test:visual
```

GraphQLクライアントとApplication E2Eは再実装に合わせて整備します。表示差分を確認せずに、テストを通す目的だけでVisual Regression Testのsnapshotを更新しません。

## GraphQL開発手順

- GraphQLクライアントは再実装予定です。配置とCodegen設定はArchitecture正本に従って整備します。
- API契約の正本は`memoria-api/schemas/graphql`です。
- APIスキーマ変更時は、その契約を提供するAPI側のPRまたはcommitを示し、null許容性、scalar、upload、paginationの意味を確認します。
- 判断を記録せず、API契約の不一致を推測によるクライアント側回避策で隠しません。

## 記述言語

- Memoriaの開発作業で人間が読む自然言語は、原則として日本語で記述します。
- 対象にはIssue、PR、commit message、レビューコメント、ドキュメント、コードコメント、作業記録、GitHub上の説明文などを含みます。
- branch名、コード、識別子、コマンド、API名、ライブラリ名、固有の技術用語など、日本語化が不自然または可読性を損なうものは英語のままで構いません。
- 既存の英語表記を機械的に翻訳することは目的とせず、新規作成・更新する自然言語へこの方針を適用します。
- AIが人間向けの文章を作成または外部サービスへ書き込む場合は、実行前にこの言語方針に従っていることを確認します。

## 作業規約

1. 編集前に対象のroute、component・feature、provider、GraphQL operation、テストを確認します。
2. 別のUIシステムを追加する前に、既存のMantine部品とMemoriaの実装パターンを優先します。
3. ユーザー向け文言には`memoria-design/content/ubiquitous.mdx`のユビキタス言語を使用します。
4. 横断変更が明示されていない限り、変更範囲をこのリポジトリ内に限定します。
5. 横断変更ではリポジトリごとにブランチとPRを分け、契約上の依存関係を相互リンクします。
6. ロジックには単体テスト、重要なUI挙動にはStorybookまたはPlaywrightの検証を追加します。Test Levelは実装単位ではなく守るcontractに応じて選択します。
7. UI変更ではScreen Specification、Prototype、変更前contractと比較し、visual / behavioral / responsive regressionを確認します。
8. 実行できなかったQuality Gateを成功扱いせず、確認済みと未確認を明確に報告します。
9. 明示的なセキュリティレビューなしに、認証、Cookie、CSRF、環境変数の公開範囲を変更しません。
10. 実装中にProduct / Architecture上の重要な未決事項が判明した場合は推測で補完せず、合意を得てから進めます。

## コードレビュー規則

- サーバー側のシークレット、token、未検証の環境変数がブラウザへ公開される変更を指摘します。
- 既存の認証guardを通らずに認証済みデータへアクセスできる変更を指摘します。
- 生成コードが古いGraphQL変更や、API契約への依存が示されていない変更を指摘します。
- ユーザー、画像グループ、pagination connection間でデータが混ざる可能性のあるcache更新を指摘します。
- ファイルサイズ、Content-Type、認可、失敗処理が不足したupload・download処理を指摘します。
- Memoriaのユビキタス言語と一致しないユーザー向け文言を指摘します。
- Storybook・VRTへの対応方針が示されていない表示変更を指摘します。
- Goalとして完了・検証できない巨大Issue、工程別Phase、長期Feature branchを前提とする変更を指摘します。
- Windowsホストからの直接実行、OS間の`node_modules`共有、依存関係の未記録など、標準ローカル環境の再現性を損なう手順を指摘します。
- フォーマットなど機械的に判定できる項目はBiome、TypeScript、テスト、CIへ任せます。
