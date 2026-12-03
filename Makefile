# Makefile для настройки Godot-проекта из project_config.yaml
# Использование: make setup, make new_project NAME=my_game

SHELL := /bin/bash

GREEN := \033[0;32m
YELLOW := \033[0;33m
NC := \033[0m

.PHONY: help setup setup-name setup-icon setup-bundle-id setup-version show-config test new_project

help:
	@echo "$(GREEN)Доступные команды:$(NC)"
	@echo ""
	@echo "  $(YELLOW)make setup$(NC)              - Заполнить все поля из project_config.yaml"
	@echo "  $(YELLOW)make setup-name$(NC)         - Только название приложения"
	@echo "  $(YELLOW)make setup-bundle-id$(NC)    - Только bundle id и team id"
	@echo "  $(YELLOW)make setup-icon$(NC)         - Только иконку"
	@echo "  $(YELLOW)make setup-version$(NC)      - Только версию и номер сборки"
	@echo "  $(YELLOW)make show-config$(NC)        - Показать конфиг и текущие значения"
	@echo "  $(YELLOW)make new_project NAME=x$(NC) - Создать новый проект из шаблона"
	@echo "  $(YELLOW)make test$(NC)               - Логика кора + дымовой тест setup"
	@echo ""
	@echo "Конфигурация: $(YELLOW)project_config.yaml$(NC)"

setup:
	@./scripts/setup_project.sh

setup-name:
	@./scripts/setup_project.sh --only name

setup-bundle-id:
	@./scripts/setup_project.sh --only bundle

setup-icon:
	@./scripts/setup_project.sh --only icon

setup-version:
	@./scripts/setup_project.sh --only version

show-config:
	@echo "$(YELLOW)project_config.yaml:$(NC)"
	@cat project_config.yaml
	@echo ""
	@echo "$(YELLOW)Сейчас в проекте:$(NC)"
	@echo "  name:      $$(grep -m1 '^config/name=' project.godot)"
	@echo "  bundle:    $$(grep -m1 '^application/bundle_identifier' export_presets.cfg)"
	@echo "  short:     $$(grep -m1 '^application/short_version' export_presets.cfg)"
	@echo "  build:     $$(grep -m1 '^application/version=' export_presets.cfg)"
	@echo "  core:      $$(grep -m1 '^const APP_NAME' core/config/core_settings.gd)"

test:
	@./scripts/run_tests.sh
	@./scripts/test_setup.sh

new_project:
	@if [ -z "$(NAME)" ]; then echo "Usage: make new_project NAME=my_game BUNDLE_ID=com.studio.my_game"; exit 1; fi
	@BUNDLE_ID="$(BUNDLE_ID)" bash new_project.sh "$(NAME)"

.DEFAULT_GOAL := help
