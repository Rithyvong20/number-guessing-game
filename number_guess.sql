CREATE DATABASE number_guess;
\connect number_guess

BEGIN;

CREATE TABLE users (
    user_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username varchar(22) NOT NULL UNIQUE
);

CREATE TABLE games (
    game_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id integer NOT NULL REFERENCES users (user_id),
    guesses integer NOT NULL CHECK (guesses > 0)
);

CREATE INDEX games_user_id_idx ON games (user_id);

COMMIT;
