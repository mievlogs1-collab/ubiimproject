# UBIIM
### Automate Everything. Intelligently.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.4-blue)](https://typescriptlang.org)
[![Node.js](https://img.shields.io/badge/Node.js-20-green)](https://nodejs.org)

UBIIM is a production-grade workflow automation platform. Connect any app, automate any process, build AI-powered flows — all from a visual canvas.

---

## Quick Start

```bash
# 1. Clone
git clone https://github.com/your-org/ubiim.git && cd ubiim

# 2. Deploy (one command)
chmod +x deploy.sh && ./deploy.sh
```

That's it. The script handles everything: dependencies, build, Docker, database setup.

---

## What's Included

| Package | Description |
|---------|-------------|
| `@ubiim/types` | Shared TypeScript interfaces |
| `@ubiim/engine` | Workflow execution engine — DAG, retry, timeout, pin data |
| `@ubiim/blocks` | 50 production-ready blocks (triggers, flow, data, utils) |
| `@ubiim/api` | Fastify REST + WebSocket server |
| `@ubiim/canvas` | React 18 visual editor with real-time execution |

---

## Stack

**Backend:** Node.js 20 · TypeScript · Fastify · PostgreSQL · Redis · BullMQ · TypeORM

**Frontend:** React 18 · Zustand · React Flow · Tailwind CSS · Framer Motion · Monaco Editor

**Infrastructure:** Docker · Nginx · Let's Encrypt SSL · GitHub Actions CI/CD

---

## Environment Variables

Copy `.env.example` to `.env`:

```bash
cp .env.example .env
```

| Variable | Description |
|----------|-------------|
| `UBIIM_ENCRYPTION_KEY` | 64-char hex key for AES-256-GCM credential encryption |
| `JWT_SECRET` | Secret for signing JWT tokens (min 32 chars) |
| `WEBHOOK_BASE_URL` | Public URL where webhooks are received |
| `DATABASE_URL` | PostgreSQL connection string |
| `REDIS_URL` | Redis connection string |

Generate secure keys:
```bash
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

---

## Development

```bash
npm install

# Start all services (API + Canvas + DB + Redis)
docker-compose up -d db redis
npm run dev

# API at:    http://localhost:3000
# Canvas at: http://localhost:5173
```

---

## Production Deployment

```bash
# Option 1: One-command deploy
./deploy.sh

# Option 2: Docker Compose
cp .env.example .env   # fill in values
docker-compose -f docker-compose.prod.yml up -d

# Option 3: CI/CD — push to main branch
# GitHub Actions automatically builds + deploys via .github/workflows/ci.yml
```

### SSL Setup

```bash
# Get Let's Encrypt certificate
docker-compose -f docker-compose.prod.yml run --rm certbot \
  certonly --webroot -w /var/www/certbot \
  -d ubiim.io -d app.ubiim.io \
  --email admin@ubiim.io --agree-tos
```

---

## Architecture

```
[Browser] ──HTTP+WS──► [Nginx]
                           │
              ┌────────────┼────────────┐
              │            │            │
          [Canvas]      [API]       [Webhooks]
          React SPA   Fastify       /webhook/*
                          │
                    ┌─────┼─────┐
                    │           │
               [PostgreSQL]   [Redis]
                           [BullMQ Workers]
                                  │
                          [FlowExecutor]
                         [BlockRegistry]
                        [50+ Blocks]
```

---

## Adding New Blocks

```typescript
// packages/blocks/src/communication/my-block.block.ts
import type { UBlockDefinition, UItem } from '@ubiim/types';

export const MyBlock: UBlockDefinition = {
  meta: {
    type: 'comm.myblock',
    displayName: 'My Block',
    description: 'Does something useful.',
    icon: 'https://cdn.simpleicons.org/myservice',
    color: '1A56DB',
    category: 'communication',
    tags: ['my', 'block'],
    version: 1,
  },
  inputs:  [{ name: 'main' }],
  outputs: [{ name: 'main' }, { name: 'error' }],
  fields: [],

  async execute(ctx): Promise<UItem[][]> {
    const results: UItem[] = [];
    for (let i = 0; i < ctx.getInputItems().length; i++) {
      const item = ctx.getInputItem(i);
      results.push(ctx.buildOutputItem({ done: true }, item));
    }
    return [results];
  },
};
```

Then add it to `packages/blocks/src/index.ts` — it's automatically available in the API and canvas.

---

## API Reference

**Auth**
```
POST /api/auth/register   → { accessToken, refreshToken, user, workspace }
POST /api/auth/login      → { accessToken, refreshToken, user }
GET  /api/auth/me         → { id, email, firstName, lastName }
```

**Flows**
```
GET    /api/flows              → list flows
POST   /api/flows              → create flow
GET    /api/flows/:id          → get flow with blocks
PUT    /api/flows/:id          → update flow
POST   /api/flows/:id/execute  → manual trigger → { executionId }
POST   /api/flows/:id/activate → go live
```

**Webhooks (public)**
```
POST /webhook/:path  → triggers active flow with that webhook path
```

**WebSocket**
```
WS /ws?token=JWT
→ subscribe:   { type: "subscribe",   executionId: "..." }
← block:start: { type: "block:start", blockId: "...", executionId: "..." }
← block:done:  { type: "block:success", itemCount: 3, durationMs: 45 }
← flow:done:   { type: "flow:done", status: "success", durationMs: 1240 }
```

---

## Free Features

Everything is free. No enterprise tier. No feature gates.

- ✅ Git Sync — sync flows to any Git repository
- ✅ SSO — (configure your own OAuth provider)
- ✅ Variables — workspace-level variables
- ✅ Unlimited executions
- ✅ Real-time debugging
- ✅ Retry + timeout + error routing
- ✅ WebSocket live updates

---

## License

MIT — free for commercial and personal use.

---

*UBIIM — Built from first principles. Inspired by the best, improved everywhere.*
