create schema if not exists common;

create schema if not exists raw;


use schema raw;

create or replace table employee (
    emp_id          varchar,
    name            varchar,
    title           varchar,
    phone_number    varchar,
    email_address   varchar,
    address         varchar

)