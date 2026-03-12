resource "aws_s3_bucket" "app_assets" {
  bucket = "mocloud-app-assets"
}

resource "aws_s3_bucket" "logs" {
  bucket = "mocloud-logs"
}
