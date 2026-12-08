#!/bin/bash
rails db:reset
psql --dbname=pr_tracker_development < $1
