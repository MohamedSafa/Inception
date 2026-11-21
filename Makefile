COMPOSE = docker compose -f srcs/docker-compose.yml
DATA = /home/msafa/data

all: up

up:
	mkdir -p $(DATA)/mariadb $(DATA)/wordpress
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

.PHONY: all up down
