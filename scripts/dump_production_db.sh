#!/bin/bash

source .env

pg_dump \
--dbname=$EXTERNAL_DATABASE_URL \
-n public \
--no-owner > prod-dump.sql

echo 'wrote dump to prod-dump.sql'
