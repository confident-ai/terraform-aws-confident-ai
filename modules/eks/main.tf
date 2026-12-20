locals {
  name            = "${var.confident_application_name}-${var.confident_environment}"
  node_group_name = "${var.confident_region_prefix}il${var.confident_application_code}${var.confident_environment_code}001"
}

data "aws_iam_policy" "ebs_csi_driver" {
  arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

resource "aws_iam_role" "ebs_csi_driver" {
  name = "${local.name}-ebscsi-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Action    = ["sts:AssumeRole", "sts:TagSession"]
        Principal = { Service = "pods.eks.amazonaws.com" }
      }
    ]
  })

  tags = merge({ Name = "${local.name}-ebscsi-role" }, var.confident_tags)
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver" {
  role       = aws_iam_role.ebs_csi_driver.name
  policy_arn = data.aws_iam_policy.ebs_csi_driver.arn
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = "${local.name}-eks"
  kubernetes_version = var.confident_kubernetes_version

  vpc_id = var.confident_vpc_id

  deletion_protection = var.confident_eks_deletion_protection

  create_iam_role          = true
  attach_encryption_policy = true

  endpoint_private_access = true
  endpoint_public_access  = var.confident_public_eks

  endpoint_public_access_cidrs = var.confident_public_eks ? var.confident_public_access_cidrs : ["0.0.0.0/0"]

  control_plane_subnet_ids = var.confident_private_subnet_ids

  create_security_group      = true
  security_group_description = "Confident AI EKS cluster security group"

  addons = {
    coredns = {
      most_recent = true
    }
    eks-pod-identity-agent = {
      before_compute = true
      most_recent    = true
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      most_recent    = true
      before_compute = true
    }
    aws-ebs-csi-driver = {
      most_recent = true
      pod_identity_association = [
        {
          role_arn        = aws_iam_role.ebs_csi_driver.arn
          service_account = "ebs-csi-controller-sa"
        }
      ]
    }
  }

  authentication_mode                      = "API_AND_CONFIG_MAP"
  enable_cluster_creator_admin_permissions = true

  access_entries = trimspace(var.confident_eks_admin_arn) != "" ? {
    admin = {
      principal_arn = var.confident_eks_admin_arn
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  } : {}

  dataplane_wait_duration = "60s"

  enabled_log_types                      = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  create_cloudwatch_log_group            = true
  cloudwatch_log_group_retention_in_days = var.confident_cloudwatch_logs_retention_in_days
  create_kms_key                         = true
  enable_kms_key_rotation                = false
  kms_key_enable_default_policy          = false

  # No OIDC provider — the app + add-ons use EKS Pod Identity.
  enable_irsa                  = false
  enable_auto_mode_custom_tags = false

  create_node_security_group                   = true
  node_security_group_enable_recommended_rules = true
  node_security_group_description              = "Confident AI EKS node group security group"
  node_security_group_use_name_prefix          = true

  subnet_ids = var.confident_private_subnet_ids
  eks_managed_node_groups = {
    default = {
      name                           = local.node_group_name
      instance_types                 = var.confident_node_instance_types
      ami_type                       = var.confident_node_ami_type
      use_latest_ami_release_version = false
      ami_release_version            = var.confident_node_ami_release_version

      min_size     = var.confident_node_group_min_size
      max_size     = var.confident_node_group_max_size
      desired_size = var.confident_node_group_desired_size

      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = var.confident_node_disk_size
            volume_type           = "gp3"
            encrypted             = true
            delete_on_termination = true
          }
        }
      }

      tags = { Name = local.node_group_name }
    }
  }

  tags = merge(
    {
      Name = "${local.name}-eks"
    },
    var.confident_tags
  )
}
