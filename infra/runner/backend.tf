terraform {
  backend "s3" {
    bucket       = "exactaprep-ecs-bucket"
    key          = "runnner/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true

  }
}
