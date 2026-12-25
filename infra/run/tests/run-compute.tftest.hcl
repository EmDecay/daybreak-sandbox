# Test-only provider override. These inert strings prevent credential discovery.
provider "aws" {
  region                      = "us-west-2"
  access_key                  = "offline"
  secret_key                  = "offline"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
}

variables {
  tags    = { Namespace = "synthetic-lab", AttemptId = "22222222-2222-4222-8222-222222222222", RunId = "11111111-1111-4111-8111-111111111111" }
  compute = { instance_type = "m6i.large", root_gib = 32 }
  images  = jsondecode(file("tests/foundation.json")).images
  hosts = {
    worker  = { subnet_id = "subnet-11111111111111111", security_group_id = "sg-11111111111111111" }
    target  = { subnet_id = "subnet-22222222222222222", security_group_id = "sg-22222222222222222" }
    gateway = { subnet_id = "subnet-33333333333333333", security_group_id = "sg-33333333333333333" }
  }
}

run "isolated_hosts" {
  command = plan
  module {
    source = "../modules/run-compute"
  }

  assert {
    condition = length(aws_instance.host) == 3 && alltrue([for role, host in aws_instance.host :
      host.ami == var.images[role].ami_id && host.tags.ImageDigest == var.images[role].digest &&
      host.subnet_id == var.hosts[role].subnet_id && one(host.vpc_security_group_ids) == var.hosts[role].security_group_id &&
      !host.associate_public_ip_address && host.user_data == null &&
      one(host.metadata_options).http_endpoint == "disabled" && one(host.metadata_options).http_protocol_ipv6 == "disabled" &&
      one(host.root_block_device).encrypted && one(host.root_block_device).delete_on_termination &&
      one(host.root_block_device).volume_size == var.compute.root_gib
    ])
    error_message = "Only approved private images without metadata and with disposable encrypted volumes may launch."
  }
}

run "reject_unpinned_image" {
  command = plan
  module {
    source = "../modules/run-compute"
  }
  variables {
    images = merge(jsondecode(file("tests/foundation.json")).images, { worker = { ami_id = "latest", digest = "" } })
  }
  expect_failures = [var.images]
}

run "reject_shared_subnet" {
  command = plan
  module {
    source = "../modules/run-compute"
  }
  variables {
    hosts = {
      worker  = { subnet_id = "subnet-11111111111111111", security_group_id = "sg-11111111111111111" }
      target  = { subnet_id = "subnet-11111111111111111", security_group_id = "sg-22222222222222222" }
      gateway = { subnet_id = "subnet-33333333333333333", security_group_id = "sg-33333333333333333" }
    }
  }
  expect_failures = [var.hosts]
}

run "reject_missing_volume_bound" {
  command = plan
  module {
    source = "../modules/run-compute"
  }
  variables {
    compute = { instance_type = "m6i.large", root_gib = 0 }
  }
  expect_failures = [var.compute]
}
