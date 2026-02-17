# LOVE Court – OCR Backend

Lightweight Express server that proxies image OCR requests to the Google Cloud Vision API.
Secrets stay on the server; the Flutter Web client never touches API keys.

## Prerequisites

- Node.js 18+
- A Google Cloud project with the **Cloud Vision API** enabled
- A service account JSON key file with Vision API access

## Setup

1. Install dependencies:

```bash
cd backend
npm install
```

2. Set the Google Cloud credentials environment variable:

```bash
# Point to your service account key file
export GOOGLE_APPLICATION_CREDENTIALS="/path/to/service-account-key.json"
```

3. (Optional) Override the default port:

```bash
export PORT=8080   # default is 8080
```

## Run

```bash
node index.js
```

The server starts on `http://localhost:8080`.

## API

### POST /ocr

**Request body:**

```json
{
  "imageBase64": "<base64-encoded image>"
}
```

**Response:**

```json
{
  "text": "<extracted text>"
}
```

**Limits:** 5 MB max payload.

### GET /health

Returns `{ "status": "ok" }`.

## Flutter Web Integration

When running Flutter Web locally, pass the backend URL:

```bash
flutter run -d chrome --dart-define=OCR_BACKEND_URL=http://localhost:8080/ocr
```

Or it defaults to `http://localhost:8080/ocr` automatically.
