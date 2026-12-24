resource "aws_ecr_repository" "images" {
  for_each             = toset(["student-records-backend", "student-records-frontend"])
  name                 = each.key
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_ecr_lifecycle_policy" "keep_recent" {
  for_each   = aws_ecr_repository.images
  repository = each.value.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep the last 15 images"
      selection    = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 15 }
      action       = { type = "expire" }
    }]
  })
}

# The servers get short-lived AWS permissions from these roles, so no AWS keys are stored on them.
data "aws_iam_policy_document" "ec2" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

locals {
  ecr_policy = {
    app = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
    ci  = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
  }
}

resource "aws_iam_role" "server" {
  for_each           = local.ecr_policy
  name               = "${var.project}-${each.key}"
  assume_role_policy = data.aws_iam_policy_document.ec2.json
}

resource "aws_iam_role_policy_attachment" "ecr" {
  for_each   = local.ecr_policy
  role       = aws_iam_role.server[each.key].name
  policy_arn = each.value
}

resource "aws_iam_instance_profile" "server" {
  for_each = local.ecr_policy
  name     = "${var.project}-${each.key}"
  role     = aws_iam_role.server[each.key].name
}
