FROM mysql:8.0

COPY 00-users.sql 01-schema.sql 02-seed.sh /docker-entrypoint-initdb.d/
RUN chmod 644 /docker-entrypoint-initdb.d/02-seed.sh
