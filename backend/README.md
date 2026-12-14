# Dysgraphia API

REST API for Dysgraphia, a handwriting practice app for children with dysgraphia.

Full reference with schemas: [PDF](docs/API-Docs.pdf). For the interactive version, download [docs/index.html](docs/index.html) and open it in a browser.

## Running locally

```bash
cd backend
npm ci
npm run dev
```

The server runs on `http://localhost:3036` unless `PORT` is set. Create a `backend/.env` file with these variables:

| Variable | Purpose |
| --- | --- |
| `PORT` | Server port (optional) |
| `NODE_ENV` | `development` prints emails and reset links to the console instead of sending them |
| `CLIENT_URL` | Frontend origin allowed by CORS |
| `CONNECTION_STRING` | MongoDB connection string |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` | Mail server |
| `EMAIL_FROM` | Sender address |
| `FRONTEND_VERIFY_URL` | Page the email verification link opens |
| `FRONTEND_RESET_URL` | Page the password reset link opens |
| `JWT_SECRET` | Secret that signs access tokens |

## Endpoints

| Method | Path | Description |
| --- | --- | --- |
| GET | `/api/health` | Health check |
| POST | `/api/auth/register` | Register a new user |
| POST | `/api/auth/verify-email` | Verify an email address |
| POST | `/api/auth/forgot-password` | Request a password reset link |
| POST | `/api/auth/reset-password` | Set a new password |
| POST | `/api/auth/login` | Log in, get an access token |
| POST | `/api/auth/refresh-token` | Get a new access token |
| POST | `/api/auth/logout` | Log out |
| GET | `/api/auth/me` | Current user (needs access token) |

Request bodies are JSON (`application/x-www-form-urlencoded` is also accepted).

**Rate limits per IP:** all `/api/auth` routes share 10 requests per 15 minutes. Going over returns `429` with a plain-text message.

A missing or wrongly typed field that the server does not check can return `500`.

## Health

### `GET /api/health`

`200`

```json
{ "status": "OK" }
```

## Authentication

Every response body below has the form `{ "message": "..." }`.

### `POST /api/auth/register`

Creates an unverified account and emails a verification link that expires in 24 hours.

```json
{ "username": "student01", "email": "parent@example.com", "password": "S3cure-passw0rd" }
```

| Status | Meaning |
| --- | --- |
| `201` | Account created |
| `400` | A field is missing, or the email or username is already taken |

### `POST /api/auth/verify-email`

```json
{ "token": "<token from the email link>" }
```

| Status | Meaning |
| --- | --- |
| `200` | Email verified |
| `400` | Token is missing, invalid or expired |

### `POST /api/auth/forgot-password`

Sends a reset link that expires in 1 hour.

```json
{ "email": "parent@example.com" }
```

| Status | Meaning |
| --- | --- |
| `200` | Reset link sent |

> **Known issue:** if no account matches the email, no response is sent.

### `POST /api/auth/reset-password`

```json
{ "token": "<token from the email link>", "newPassword": "N3w-passw0rd" }
```

| Status | Meaning |
| --- | --- |
| `200` | Password changed |
| `400` | Token is invalid or expired |

### `POST /api/auth/login`

```json
{ "email": "parent@example.com", "password": "S3cure-passw0rd" }
```

Returns `{ "accessToken": "<jwt>", "user": { "id", "username", "email", "role" } }` and sets a `refreshToken` httpOnly cookie (7 days, path `/api/auth`). The access token lasts 15 minutes; send it as `Authorization: Bearer <accessToken>`.

| Status | Meaning |
| --- | --- |
| `200` | Logged in |
| `400` | Email or password missing |
| `401` | Wrong email or password |
| `403` | Email not verified yet |

### `POST /api/auth/refresh-token`

No body; uses the `refreshToken` cookie (call with `credentials: "include"`). Returns the same body as login and replaces the cookie; each refresh token works once.

| Status | Meaning |
| --- | --- |
| `200` | New tokens issued |
| `401` | Cookie missing, invalid or expired |

### `POST /api/auth/logout`

Revokes the refresh token and clears the cookie. Always `200`.

### `GET /api/auth/me`

Needs `Authorization: Bearer <accessToken>`. Returns `{ "user": { ... } }`, or `401` if the token is missing, invalid or expired.
