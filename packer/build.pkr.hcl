
build {
  name = "web-server-ami"
  sources = [
    "source.amazon-ebs.web_server"
  ]

  # Update system packages
  provisioner "shell" {
    inline = [
      "echo 'Updating system packages...'",
      "sudo dnf update -y",
      "echo 'System update complete.'"
    ]
  }

  # Copy web setup script
  provisioner "file" {
    source      = "${path.root}/scripts/web-setup.sh"
    destination = "/tmp/web-setup.sh"
  }

  # Copy index.html from root directory
  provisioner "file" {
    source      = "${path.root}/index.html"
    destination = "/tmp/index.html"
  }


  # Execute web setup script
  provisioner "shell" {
    inline = [
      "chmod +x /tmp/web-setup.sh",
      "sudo bash /tmp/web-setup.sh '${var.environment}'"
    ]
  }

  # Cleanup
  provisioner "shell" {
    inline = [
      "echo 'Cleaning up...'",
      "sudo rm -rf /tmp/web-setup.sh",
      "sudo dnf clean all",
      "echo 'Build complete!'"
    ]
  }

  # Output AMI details
  post-processor "manifest" {
    output     = "${path.root}/manifest.json"
    strip_path = true
  }
}
