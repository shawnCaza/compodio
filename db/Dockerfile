FROM mysql:8.0

COPY 00-users.sql 01-schema.sql 02-seed.sh 03-show-interactions.sql 04-tag-searches.sql 05-taddy-show-checks.sql 06-podcast-pages.sql 07-episode-dates.sql 08-episode-show-checks.sql /docker-entrypoint-initdb.d/
RUN chmod 644 /docker-entrypoint-initdb.d/02-seed.sh
