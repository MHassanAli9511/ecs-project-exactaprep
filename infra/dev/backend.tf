terraform {
  backend "s3" {
    bucket       = "exactaprep-ecs-bucket"
    key          = "dev/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true

  }
}
