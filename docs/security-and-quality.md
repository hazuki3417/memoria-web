# Security and Quality設定

この文書は、Private Repository・GitHub Proで運用するmemoria-webのGitHub管理画面で確認・設定する項目をまとめたものです。共通方針は`memoria-design/content/ci-cd.mdx`および`content/branch-strategy.mdx`を正本とします。

## 1. セキュリティ機能

`Settings` → `Advanced Security`で、利用可能な次の機能を確認し、有効化します。

- Dependency graph
- Dependabot alerts
- Dependabot security updates
- Secret scanning
- Push protection
- Private vulnerability reporting

Dependabotの定期的なversion updatesは`.github/dependabot.yml`で管理します。npmは日次、GitHub Actionsは週次で確認し、更新PRは通常のQuality Gateで検証します。Dependabotの自動生成タイトルは日本語規約の例外です。

Private vulnerability reportingを有効にした後、`Security` → `Advisories`から非公開報告フォームが利用できることを確認します。

## 2. Code scanning

Private Repository・GitHub Proの運用ではCodeQLによるCode scanningを採用しません。CodeQL Workflowと関連設定・必須checkは設けません。

## 3. Quality Gate

Quality Gateの共通原則は`memoria-design/content/ci-cd.mdx`を正本とします。Webの実行可能な検査対象・実行条件は`.github/workflows/quality-gate.yml`と`.github/config/path-filters.json`で管理します。

## 4. ブランチRuleset

`develop`と`main`のRulesetでは`Quality Gate Result`を必須checkとします。`develop`にはDependabot自動mergeの厳格な成立条件に従い`Dependabot Auto-merge Policy`も要求します。実際の設定はCIでcheck名と成功を確認したうえで行います。

## 5. 設定確認

1. `Settings` → `Advanced Security`で利用可能なSecurity機能を確認する。
2. Dependabotが設定ファイルを認識し、npmとGitHub Actionsの更新PRを作成できることを確認する。
3. Private vulnerability reportingの利用可否を確認する。
4. Required Checksを設定する場合、対象Workflowが有効であることを確認する。
5. Quality Gateのトリガー変更時は、実行対象と必要な検査を確認する。

GitHub管理画面でしか変更できない設定は、この文書を追加しただけでは有効になりません。
