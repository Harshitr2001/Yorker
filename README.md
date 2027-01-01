
# Yorker

An MVP for a cricket fantasy app, made to understand how fantasy cricket apps could have been made, scaled, and used. This app is made using Flutter, and the backend is in TypeScript + Node.js, Express with Redis for caching, and RabbitMQ for offloading async tasks. The database used for this app is Postgres, and the ORM is Sequelize.

You can login with any username and password of 6 digits , no need to signup or create account:

For example:

username - akipiD
password - 123456

Just a try effort, adding more features and improving it :)

You can use the Android app (version 1.1.0, Android 7 or newer) at: [Download APK](https://drive.google.com/file/d/1-CYUAqBq39PC5Hs9KTyGFBPuLMpWu2Hz/view?usp=sharing)

## Screenshots

| Log in | Tournaments | Upcoming matches | Create a team |
| --- | --- | --- | --- |
| <img src="./screenshots/login.jpeg" alt="Log in screen" width="200"> | <img src="./screenshots/tournaments.jpeg" alt="Tournaments screen" width="200"> | <img src="./screenshots/matches.jpeg" alt="Upcoming matches screen" width="200"> | <img src="./screenshots/create-team.jpeg" alt="Create a team screen" width="200"> |

| My teams | Completed matches | Leaderboard | Team result |
| --- | --- | --- | --- |
| <img src="./screenshots/my-teams.jpeg" alt="My teams screen" width="200"> | <img src="./screenshots/completed.jpeg" alt="Completed matches screen" width="200"> | <img src="./screenshots/leaderboard.jpeg" alt="Leaderboard screen" width="200"> | <img src="./screenshots/team-result.jpeg" alt="Team result screen" width="200"> |

The completed matches shown here are demo data with invented scores.

## Run it locally

You need Node.js 20+, Flutter, Postgres and Redis. RabbitMQ is optional: without it, matches are scored directly instead of through a queue.

**Backend**

```bash
createdb -U postgres yorker_2
cd backend
cp .env.example .env     # then fill in the secrets
npm install
npm run seed             # IPL 2027 teams and squads, with placeholder fixtures
npm run seed:demo        # optional: finished demo matches with leaderboards
npm start                # http://localhost:4002
```

To use [Neon](https://neon.com) instead of a local Postgres, run this in `backend` before seeding. It puts `DATABASE_URL` in `.env`, which then takes priority:

```bash
neon link                # pick your Neon project
neon deploy              # applies neon.ts and pulls the connection strings
npm run db:sync          # creates the tables
```

**App**

```bash
cd yorker
flutter run
```

The app uses the live server at `https://yorker-api.onrender.com` by default. To use your local backend, run `flutter run --dart-define=BASE_URL=http://localhost:4002`. On a real phone, replace `localhost` with your computer's address on the network.

**Submitting scores**

Score submission needs the `SCORE_SUBMIT_KEY` from `.env`. Scoring a match completes it and ranks every team.

```bash
curl -X POST http://localhost:4002/api/v1/match/submit-scores/<matchId> \
  -H "x-score-key: <SCORE_SUBMIT_KEY>" -H "Content-Type: application/json" \
  -d '{"scoreBoard": [{"playerId": "<playerId>", "runs": 45, "wickets": 2}]}'
```

**Deploy to Render**

`render.yaml` sets up the API and its Redis cache on Render's free plan, with Postgres on Neon. In Render, choose New > Blueprint, pick this repo and paste your pooled Neon `DATABASE_URL` when asked. Create the tables first with `npm run db:sync`.

**Tests**

```bash
cd backend && npm test
cd yorker && flutter test
```
