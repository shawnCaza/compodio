FROM mysql:8.0

COPY 00-users.sql 01-schema.sql 02-seed.sh 03-show-interactions.sql 04-tag-searches.sql /docker-entrypoint-initdb.d/
RUN chmod 644 /docker-entrypoint-initdb.d/02-seed.sh
COPY 10-suggestion-engagement.sql 11-audience-listening-index.sql /docker-entrypoint-initdb.d/
