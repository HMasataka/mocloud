resource "aws_dynamodb_table" "app" {
  name         = "mocloud-app"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}
