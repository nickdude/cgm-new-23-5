# CGM Backend

Node.js + Express backend scaffold for the CGM app.

## Structure

- `src/config` - environment, database, Firebase, socket configuration
- `src/core` - shared constants, utilities, errors, logger, middlewares
- `src/modules` - isolated feature modules
- `src/websocket` - realtime socket handling
- `src/jobs` - background tasks
- `src/docs` - API docs setup
- `uploads` - file upload storage

## Start

```bash
npm install
npm run dev
```
