# Prisha Pharma — Telecaller App

Flutter telecalling app: a scoped client call queue, call status and notes, and in-app messaging to Medical Representatives.

**Stack:** Flutter · Dart · Riverpod 3 · go_router · Dio · Drift (SQLite) · Google Fonts

## Overview

The telecalling side of the Prisha Pharma platform. Each telecaller works their own queue of assigned clients, logs the outcome and notes of every call, and can pass a lead to a Medical Representative through in-app messaging — with no Firebase or third-party push dependency.

## Features

- Call queue scoped to the clients assigned to the signed-in telecaller
- Call status and free-text notes recorded against each client
- In-app messaging to a Medical Representative, served by the Laravel backend
- Direct dialling from the queue through the device dialler
- Client list available offline and reconciled through a server sync-state endpoint

## Technical highlights

- Riverpod 3 state management with go_router navigation and a Dio API client
- Drift (SQLite) local store for the offline client list
- Messaging implemented entirely against the project's own REST API — deliberately no Firebase
- Sanctum bearer-token authentication shared with the MR app

## Related repositories

- [`prishapharmacrm`](https://github.com/riteshlahabar/prishapharmacrm) — Laravel 13 backend, admin panel and REST API
- [`prishapharmamrapp`](https://github.com/riteshlahabar/prishapharmamrapp) — Companion Flutter app for Medical Representatives

---

Built with **Claude Code (Claude Max)** as the primary development workflow — agent-driven feature delivery, specification and documentation-first development, AI code review and automated test generation.

**Ritesh Lahabar** — Flutter & Laravel developer, Amravati, India  
[GitHub](https://github.com/riteshlahabar) · [LinkedIn](https://www.linkedin.com/in/ritesh-lahabar-0a674b170)
