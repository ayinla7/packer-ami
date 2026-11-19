.PHONY: help init format validate build build-debug clean

PACKER_DIR := $(shell pwd)
ENVIRONMENT ?= development
AWS_REGION ?= eu-west-2
VERSION := $(shell cat ../VERSION)
BUILD_TIMESTAMP := $(shell date -u +%Y%m%d-%H%M%S)

init:
	@echo "Initializing Packer..."
	packer init .

format:
	@echo "Formatting Packer files..."
	packer fmt .

validate: init
	@echo "Validating Packer configuration..."
	packer validate . 

build: init validate
	@echo "Building AMI for environment: $(ENVIRONMENT)"
	@echo "AWS Region: $(AWS_REGION)"
	packer build .

build-debug: init validate
	@echo "Building AMI with debug output..."
	@echo "Environment: $(ENVIRONMENT)"
	@echo "AWS Region: $(AWS_REGION)"
	@echo "Version: $(VERSION)"
	PACKER_LOG=1 packer build \
		-debug \
		-var="environment=$(ENVIRONMENT)" \
		-var="region=$(AWS_REGION)" \
		-var="ami_version=$(VERSION)" \
		.

clean:
	@echo "Cleaning up Packer build artifacts..."
	rm -f manifest.json crash.log

.DEFAULT_GOAL := help
