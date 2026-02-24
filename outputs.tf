output "dev_node_ip" { # Output the public IP of the dev instance
  value = aws_instance.dev_node.public_ip # Reference to the instance's public IP attribute
}
