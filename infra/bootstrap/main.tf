resource "aws_s3_bucket" "ecs_bucket" {
  bucket = "exactaprep-ecs-bucket"

  tags = {
    Name = "exactaprep-ecs-bucket"
  }
}

resource "aws_s3_bucket_versioning" "ecs_bucket_versioning" {
  bucket = aws_s3_bucket.ecs_bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "ecs_bucket_sse" {
  bucket = aws_s3_bucket.ecs_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "ecs_bucket_public_access" {
  bucket = aws_s3_bucket.ecs_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}