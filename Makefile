COMPOSE = docker compose -f srcs/docker-compose.yml
DATA = /home/msafa/data

all: up

up:
	mkdir -p $(DATA)/mariadb $(DATA)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

clean:
	$(COMPOSE) down --rmi all

fclean:
	$(COMPOSE) down --rmi all -v
	docker run --rm -v /home/msafa:/home alpine:3.23 rm -rf /home/data

re: fclean all

.PHONY: all up down clean fclean re
