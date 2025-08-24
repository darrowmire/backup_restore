#!/bin/bash


DUMP_FILE="${DUMP_FILE:-dump.sql}"
PG_PASS="${PG_PASS:-supersecretpassword}"

pull_dump(){
  curl "https://hackattic.com/challenges/backup_restore/problem?access_token=$TOKEN" | jq -r .dump |base64 -d | funzip > $DUMP_FILE
}

create_db(){
  echo "Bringing up postgres"
  docker run -d -p 5432:5432 --name postgres -e POSTGRES_PASSWORD=$PG_PASS -d postgres >/dev/null
  while true
  do
    PGPASSWORD=$PG_PASS pg_isready -h localhost -U postgres -q && break
  done
}
do_work(){
  echo "Restoring dump"
  pg_command < $DUMP_FILE
  echo "Pulling data"
  OUTPUT=$(pg_command -d 'postgres' -t -c "select json_agg(ssn) from criminal_records where status='alive'")
  FORMAT_OUTPUT=$(echo $OUTPUT | jq {alive_ssns:.})
}

clean_up(){
  echo "Stopping postgres"
  docker stop postgres >/dev/null
  docker rm postgres >/dev/null
  echo "Deleting dump"
  rm $DUMP_FILE
}

push_result(){
  curl -X POST -H "Content-Type: application/json" \
   "https://hackattic.com/challenges/backup_restore/solve?access_token=$TOKEN" -d "$FORMAT_OUTPUT"
}

pg_command(){
  PGPASSWORD=$PG_PASS psql -h "localhost" -U "postgres" "$@"
}

if [ -z $TOKEN ]
then
  echo "Please specify TOKEN variable, you can get it from the website"
  exit 1
fi

pull_dump
create_db
do_work
clean_up
push_result