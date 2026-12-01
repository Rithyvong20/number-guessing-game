#!/bin/bash
set -euo pipefail

psql_cmd=(psql -X -qAt -F '|' -v ON_ERROR_STOP=1
    --username="${PGUSER:-freecodecamp}" --dbname=number_guess)

printf '%s\n' 'Enter your username:'
IFS= read -r username || exit 0

IFS='|' read -r games best < <(
    "${psql_cmd[@]}" -v "username=$username" <<'SQL'
SELECT count(*), coalesce(min(g.guesses), 0)
FROM games AS g
JOIN users AS u USING (user_id)
WHERE u.username = :'username';
SQL
)

if (( games > 0 )); then
    printf 'Welcome back, %s! You have played %s games, and your best game took %s guesses.\n' "$username" "$games" "$best"
else
    printf 'Welcome, %s! It looks like this is your first time here.\n' "$username"
fi

random_value=$RANDOM
while (( random_value >= 32000 )); do
    random_value=$RANDOM
done
secret=$((random_value % 1000 + 1))
tries=0

printf '%s\n' 'Guess the secret number between 1 and 1000:'
while IFS= read -r guess; do
    tries=$((tries + 1))
    if [[ ! $guess =~ ^([+-]?)(0*)([0-9]+)$ ]]; then
        printf '%s\n' 'That is not an integer, guess again:'
        continue
    fi

    sign=${BASH_REMATCH[1]}
    digits=${BASH_REMATCH[3]}
    if [[ $sign == "-" ]]; then
        printf "%s\n" "It's higher than that, guess again:"
    elif (( ${#digits} > 4 || 10#$digits > secret )); then
        printf "%s\n" "It's lower than that, guess again:"
    elif (( 10#$digits < secret )); then
        printf "%s\n" "It's higher than that, guess again:"
    else
        "${psql_cmd[@]}" -v "username=$username" -v "tries=$tries" <<'SQL'
WITH player AS (
    INSERT INTO users (username)
    VALUES (:'username')
    ON CONFLICT (username) DO UPDATE SET username = EXCLUDED.username
    RETURNING user_id
)
INSERT INTO games (user_id, guesses)
SELECT user_id, :'tries'::integer FROM player;
SQL
        printf 'You guessed it in %s tries. The secret number was %s. Nice job!\n' "$tries" "$secret"
        break
    fi
done
