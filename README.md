# wonka

Run giveaways from the set of attendees checked in for a Tito or Ticket Tailor event

## Local Setup

1. Wonka runs locally using Docker and Docker Compose. Make sure Docker is installed and running.
1. Create a `.env` file with the keys for the ticket providers you use (see [Ticket providers](#ticket-providers)).
  ```
  TITO_ACCOUNT_ID=
  TITO_API_KEY=
  TICKET_TAILOR_API_KEY=
  ```
1. `make dev` will run database setup/migrations, spin up the necessary containers, and the application will be available at http://localhost:5001
1. In a rails console, make a user with `User.create!(email: <EMAIL>, password: <password>)`

## Ticket providers

Wonka syncs events and checked-in attendees from [Tito](https://ti.to/docs/api) and [Ticket Tailor](https://developers.tickettailor.com/docs/api/ticket-tailor-api). A provider is enabled when its environment variables are set:

| Provider | Variables |
| --- | --- |
| Tito | `TITO_ACCOUNT_ID`, `TITO_API_KEY` |
| Ticket Tailor | `TICKET_TAILOR_API_KEY` (create one in your box office under Settings > API) |

With both enabled, the **Sync** button on the events page becomes a menu to choose which provider to sync from. Attendees are always synced from the provider their event came from.

To show attendees' Discord names instead of their real names, add a custom question titled "Discord name" to your Tito or Ticket Tailor checkout.

## Storage for images

In a local environment, uploaded images will be stored on disk. In production, you must configure an AWS S3 Bucket ([guide](https://dev.to/nickmendez/how-to-configure-active-storage-with-amazon-aws-s3-cloud-storage-h)). Set the appropriate AWS environment variables as listed in `config/storage.yml`.

## Accessing a shell

`make console` will bring up a bash prompt inside the web container. From there you can run `rails console` to access a console.

## Running tests

`make test`

## Running linters

Rubocop and Brakeman are run automatically by GitHub Actions. If you want to run them locally, you can run

`make lint`

[![Coverage Status](https://coveralls.io/repos/github/nycmkm/wonka/badge.svg)](https://coveralls.io/github/nycmkm/wonka)
