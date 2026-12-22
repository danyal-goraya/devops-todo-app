# Container registry for the two images we build
resource "aws_ecr_repository" "images" {
  for_each             = toset(["todo-frontend", "todo-backend"])
  name                 = each.key
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}
