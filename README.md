# mocloud

Terraform / ArgoCD / Atlantis をローカル環境で学習するためのリポジトリ。

クラウドへの課金なしで、インフラ構築から GitOps デプロイ、Terraform CI/CD まで体験できる。

## 前提

- Docker (Docker Desktop / OrbStack など)
- Terraform
- kubectl
- Kind
- (任意) AWS CLI

## 構成

```tree
docker-compose.yml          # LocalStack, Gitea, Atlantis
terraform/
  aws/                      # LocalStack 向け AWS リソース (S3, DynamoDB)
  cluster/                  # Kind クラスタ + ArgoCD
k8s/
  apps/nginx/               # ArgoCD が監視するサンプルアプリ
atlantis.yaml               # Atlantis リポジトリ設定
```

## 使い方

### 1. 基盤サービス起動

```bash
docker compose up -d localstack gitea
```

- LocalStack: `http://localhost:4566`
- Gitea: `http://localhost:3000`

### 2. AWS リソース作成 (Terraform + LocalStack)

```bash
cd terraform/aws
terraform init
terraform plan
terraform apply
```

リソース確認:

```bash
aws --endpoint-url=http://localhost:4566 s3 ls
aws --endpoint-url=http://localhost:4566 dynamodb list-tables
```

削除の練習:

```bash
terraform destroy
```

### 3. Kind クラスタ + ArgoCD 構築

```bash
cd terraform/cluster
terraform init
terraform apply
```

ArgoCD の初期パスワードを取得:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

ArgoCD UI に `https://localhost:30080` でアクセス (user: `admin`)。

### 4. ArgoCD で GitOps 体験

ArgoCD CLI でアプリケーションを登録:

```bash
argocd login localhost:30080 --insecure --username admin --password <上で取得したパスワード>

argocd app create nginx \
  --repo <GitリポジトリのURL> \
  --path k8s/apps/nginx \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace default \
  --sync-policy automated
```

以降 `k8s/apps/nginx/` のマニフェストを変更して push すると ArgoCD が自動でデプロイする。

ローカルで試す場合は Gitea にリポジトリを作成し、そのURLを `--repo` に指定する。

### 5. Atlantis で Terraform CI/CD 体験 (オプション)

#### Gitea の準備

1. `http://localhost:3000` で初期セットアップを行う
2. ユーザー `terraform-bot` を作成
3. Settings > Applications から API トークンを発行
4. リポジトリを作成し、このコードを push

#### Atlantis 起動

```bash
ATLANTIS_GITEA_TOKEN=<発行したトークン> docker compose up -d atlantis
```

Atlantis UI: `http://localhost:4141`

#### Webhook 設定

Gitea リポジトリの Settings > Webhooks で追加:

- URL: `http://atlantis:4141/events`
- Content Type: `application/json`
- Trigger: Pull Request Events

#### CI/CD フロー

1. ブランチを切って `terraform/aws/` 配下の `.tf` を変更
2. Gitea で Pull Request を作成
3. Atlantis が自動で `terraform plan` を実行し結果を PR にコメント
4. PR コメントで `atlantis apply` と入力すると LocalStack に適用

## 片付け

```bash
# Kind クラスタ削除
cd terraform/cluster
terraform destroy

# Docker サービス停止
docker compose down -v
```
