# Tet4D backend

One deployable application behind [contract/v1.json](contract/v1.json).
Boundaries, provider dependencies, migration and replacement steps are in
[the architecture record](../docs/architecture/portable_backend.md).
Synthetic accounts only. Nothing here is deployed.

| Path | Content |
| --- | --- |
| contract/ | The v1 API. The application routes and validates from this file |
| src/app.js | Operations, order of external steps, error codes. No provider |
| src/adapters/ | Identity, store and mail ports for a provider |
| sql/ | Players, rules and history for any PostgreSQL 16 or later |
| tools/ | Install, update, statistics, export, import and credential provisioning |
| tests/ | Shared behaviour, failure cases, host, backfill, migration, the real game |

## Tests

Use Node 22 or later. Every server below is disposable and local.

    cd backend && npm ci && npm run test:contract
    docker run -d --name tet4d-backend-db -e POSTGRES_HOST_AUTH_METHOD=trust \
      -p 127.0.0.1:54432:5432 postgres:17-alpine
    export TET4D_PG=postgres://postgres@127.0.0.1:54432/postgres
    npm run test:portable

`npm run test:supabase` needs the stack described in
[the pilot guide](../supabase/pilot/README.md) and four values from
`supabase status`: TET4D_TEST_URL, TET4D_TEST_KEY (publishable),
TET4D_TEST_SERVICE (service role) and TET4D_TEST_DB. TET4D_TEST_PREFIX is the
stack's TET4D_PATH_PREFIX, so the tests use the path that a hosted project has.
The stack's mail service must run. The suite also uses TET4D_PG and
moves all accounts of the stack to it and back. It accepts a stack only if its
first run found no accounts there. Reset an older stack.
`npm run test:godot` needs both backends, GODOT_BIN and TET4D_GODOT_PROJECT, an
imported copy of the Godot project or a pack exported from it. PYTHON_BIN names a
Python with jsonschema. Two pupils share one computer there, play real games and lose
the connection. Under each pupil's own code the export must then show what the game
itself reported: duration, levels, layers, score and actions. The test fails if one
figure is changed or if the two pupils' histories are swapped.

`npm run accept:hosted` repeats only the direct-access checks, against one hosted
project. It needs that project's own approval, recorded with `npm run approve:hosted`,
and the settings in the pilot guide.
Every refusal must name who refused, and a health check follows, because the guard
on Auth answers 500 and an outage does too. `npm run measure:hosted` takes the same
settings and about twenty minutes. It reports how a class signs in together, and
asserts nothing. Only a confirmed reply counts as signed in, and a group that is
smaller than planned is reported as incomplete.

Delete backend/node_modules before running the repository verifier. Its secret
scan also reads ignored files and refuses sample addresses in package readmes.

## Statistics for analysis

From the repository root, into an empty directory:

    TET4D_OWNER_DB=<owner connection> node backend/tools/statistics.mjs |
      "$PYTHON_BIN" tools/history/export_server.py --key KEY_FILE OUTPUT_DIRECTORY

**The scope is the whole database.** Every account with results is exported: all
classes, teachers who played, and test accounts. There is no filter by class, and the
files do not say who belongs to which class. A choice of class is separate work in
`docs/BACKLOG.md`. Export only where one person may read all of it.

It changes nothing in the database. `data_dictionary.csv` comes with the files and
gives the type, unit and meaning of every column. A pupil with two computers is one player. Codes replace the ids, and names,
emails, classes and dates are left out. The first export adds `--new-key`. Keep that
key file private and outside the repository, and use it again, so that a pupil has the
same code in every export. With a new key, old and new exports cannot be joined.
Without `pipefail` a failed query shows as "Incomplete input", and nothing is written.

A hosted project needs no database password. Replace the first command with the query
command of its signed-in CLI, which reads the statement from `statistics.mjs --print`:

    supabase db query --remote=<project> --read-only --output-format json \
      "$(node backend/tools/statistics.mjs --print)" | ...

A game of fewer than ten pieces counts only in the daily totals of `short_totals.csv`.
A pupil with two computers can have two rows there for one day. Add them.

## Install

    TET4D_OWNER_DB=<owner connection> node tools/install.mjs

Roles belong to the whole server, so run one first installation at a time.
This creates the `tet4d` schema in one transaction and loads the schema 6
document from config/schema. Create a database login, grant it `tet4d_backend`
and give the application only that login. A host builds the application with
`createApp({identity, store, mail})`, passes requests to `app.fetch` and calls
`app.maintain()` from any scheduler, every few minutes. Repeats are harmless.

An installation keeps the schema 6 document it was installed with. When that file
gains a value, such as a new piece set, give the installation the current one:

    TET4D_OWNER_DB=<owner connection> node tools/install.mjs --update

`--print` prints the same as one statement for a provider's query command. The
update waits for running writes, and changes nothing if a stored record would no
longer be accepted. To protect games still queued on clients, this updater only
accepts extensions of the two piece-set lists. Any other schema change needs a
separate migration. Repeats are harmless. Update both sides before a transfer,
because an import refuses a different document.
