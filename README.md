# 🐇 Paper Rabbit

**Paper Rabbit** is an academic research assistant and discovery platform that transforms literature reviews and scholarly exploration. Instead of forcing researchers to navigate flat lists of papers, Paper Rabbit maps scholarly work into an **interactive citation graph** and provides a personal research library workflow for tracking reading progress, notes, and tags.

The system uses live metadata from the [OpenAlex API](https://help.openalex.org/api/) (indexing over 250M+ scholarly works) rather than static or mock datasets.

## 🚀 Try It

- **Android APK**: open the latest successful run of [Build Flutter APK](https://github.com/jarvis0626/Paper_Rabbit/actions/workflows/build-apk.yml) and download the `paper-rabbit-apk` artifact.
- **Hosted API (AWS, Mumbai)**: [13-206-135-111.sslip.io/swagger-ui.html](https://13-206-135-111.sslip.io/swagger-ui.html)
- **No sign-in**: Paper Rabbit is a single-user tool with no accounts, so you can start searching straight away.

> The API runs on an always-on AWS EC2 server, so there is no cold-start delay.

<!-- Screenshots: add images to docs/screenshots/ and uncomment.
| Search | Paper details | Citation graph | Library |
|---|---|---|---|
| ![](docs/screenshots/search.png) | ![](docs/screenshots/details.png) | ![](docs/screenshots/graph.png) | ![](docs/screenshots/library.png) |
-->

---

## 📑 Table of Contents

- [Overview & Key Features](#-overview--key-features)
- [System Architecture](#-system-architecture)
- [Backend Architecture & Components](#-backend-architecture--components)
  - [Technology Stack](#technology-stack)
  - [Project Structure](#backend-project-structure)
  - [Controllers & REST Endpoints](#controllers--rest-endpoints)
  - [Service Layer](#service-layer)
  - [External Ingestion Engine (OpenAlex)](#external-ingestion-engine-openalex)
  - [Citation Graph Engine & Neo4j](#citation-graph-engine--neo4j)
  - [Relational Persistence & PostgreSQL/H2](#relational-persistence--postgresqlh2)
  - [Error Handling & RFC 9457](#error-handling--rfc-9457)
- [Frontend Architecture & Components](#-frontend-architecture--components)
  - [Technology Stack](#frontend-technology-stack)
  - [Project Structure](#frontend-project-structure)
  - [State Management & Dependency Injection](#state-management--dependency-injection)
  - [Navigation & Routing](#navigation--routing)
  - [Screens & UI Features](#screens--ui-features)
- [End-to-End Request Lifecycles](#-end-to-end-request-lifecycles)
- [API Reference](#-api-reference)
- [Configuration & Environment Variables](#-configuration--environment-variables)
- [Local Development Setup](#-local-development-setup)
- [Testing & Quality Assurance](#-testing--quality-assurance)
- [Hosted Deployment](#-hosted-deployment)
- [Future Roadmap](#-future-roadmap)

---

## 🌟 Overview & Key Features

1. **Academic Search**:
   - Keyword search and title/abstract search modes with pagination.
   - Live retrieval of authors, publication year, venues, citation counts, open-access status, and topics.

2. **Rich Paper Details**:
   - Reconstructed abstracts from OpenAlex inverted indices.
   - Author institutions, DOI links, direct open-access PDF/landing links via `url_launcher`.
   - Paginated lists of referenced works (backward citations) and citing papers (forward citations).
   - **Citations per year** bar chart built from OpenAlex `counts_by_year`, with total and peak year.
   - **Cite this paper** in APA 7, MLA 9, IEEE or BibTeX, with one-tap copy.

3. **Interactive Visual Citation Explorer**:
   - Direction-aware graph rendering: visualizes papers citing the focus paper vs. papers referenced by the focus paper.
   - Canvas pan, pinch-to-zoom, and boundary controls via `InteractiveViewer` and custom `CustomPainter`.
   - Dynamic re-centering: tap any neighbor node to re-focus the citation graph and explore deep citation trails.
   - Filter chips to toggle references or citations dynamically.
   - **2-hop expansion**: select a neighbor and tap *Expand* to load its own references and citing papers into outer columns, without losing the current view.
   - **Colour by field**: colour every node by the research field of its main OpenAlex topic, with a legend, to spot cross-disciplinary links.
   - **Links between papers**: citations among the neighbours are drawn too, so clusters around the focus paper are visible.

4. **Personal Research Library**:
   - **Papers you may be missing**: finds work that several saved papers cite, and new work that cites several of them, and names the saved papers behind each suggestion. Ranking uses the number of links and lowers papers that everybody cites.
   - Save papers with one tap.
   - Multi-stage reading workflow states: `To read` (`UNREAD`), `Reading` (`READING`), `Read` (`COMPLETED`).
   - Custom research notes (Markdown-friendly) and user-defined tags.
   - In-library search and status filtering.
   - Bibliographic metadata refresh without overwriting user notes or tags.
   - **Export the library as BibTeX** for LaTeX, Zotero or Overleaf.

5. **Dual-Database Storage Architecture**:
   - **Relational (PostgreSQL / H2)**: Structured library state, reading statuses, notes, and tags.
   - **Graph (Neo4j, Optional)**: Discovered paper nodes and directed `CITES` relationships for graph-based network queries.

---

## 🏗 System Architecture

```text
┌──────────────────────────────────────────────────────────────────┐
│                   Flutter Client (Cross-Platform)                │
│  - Presentation: Material 3, Custom Painters, InteractiveViewer   │
│  - State & DI: Flutter Riverpod (StateNotifier / Providers)       │
│  - Router: GoRouter (Deep-linking, path parameters)              │
│  - Networking: Dio HTTP Client + Error Interceptor               │
└─────────────────────────────────┬────────────────────────────────┘
                                  │
                                  │ REST / JSON (RFC 9457 Error Details)
                                  ▼
┌──────────────────────────────────────────────────────────────────┐
│                   Spring Boot 4.x API Gateway                    │
│                                                                  │
│  ┌────────────────────────┐         ┌─────────────────────────┐  │
│  │   PaperController      │         │    LibraryController    │  │
│  └───────────┬────────────┘         └────────────┬────────────┘  │
│              │                                   │               │
│  ┌───────────▼────────────┐         ┌────────────▼────────────┐  │
│  │      PaperService      │         │   PaperLibraryService   │  │
│  └─────┬────────────┬─────┘         └────────────┬────────────┘  │
│        │            │                            │               │
└────────┼────────────┼────────────────────────────┼───────────────┘
         │            │                            │
         ▼            ▼                            ▼
┌─────────────────┐ ┌─────────────────┐ ┌──────────────────────────┐
│ OpenAlex API    │ │ Neo4j Database  │ │ PostgreSQL / H2          │
│ Live scholarly  │ │ Nodes: Paper    │ │ Tables: saved_papers,    │
│ metadata        │ │ Edges: CITES    │ │ saved_paper_tags, Flyway │
└─────────────────┘ └─────────────────┘ └──────────────────────────┘
```

---

## ⚙ Backend Architecture & Components

### Technology Stack

- **Language & Runtime**: Java 21 LTS
- **Framework**: Spring Boot 4.1.0 (Spring MVC, Spring Data JPA, Spring Data Neo4j)
- **Database Migrations**: Flyway
- **Databases**:
  - Production: PostgreSQL 16+
  - Development / Testing: Embedded H2 database (in-memory or file-backed)
  - Graph Store (Optional): Neo4j 5.x
- **Documentation**: Springdoc OpenAPI / Swagger UI 2.5.0
- **Build Tool**: Maven (`mvnw` / `mvnw.cmd`)

---

### Backend Project Structure

```text
backend/src/main/java/com/paperrabbit/backend/
├── PaperRabbitBackendApplication.java     # Application entry point
├── config/
│   ├── OpenAlexConfig.java               # Configures RestClient bean with timeouts & SSL
│   ├── OpenAlexProperties.java           # Configuration properties for OpenAlex API
│   └── WebConfig.java                    # Global CORS policy & allowed browser origins
├── controller/
│   ├── PaperController.java              # /api/papers endpoints (search, details, graph)
│   └── LibraryController.java            # /api/library endpoints (CRUD for saved papers)
├── dto/
│   ├── AuthorDto.java                    # Author representation
│   ├── TopicDto.java                     # Scientific topic metadata
│   ├── PaperSummaryDto.java              # Compact paper metadata for search & lists
│   ├── PaperDetailsDto.java              # Detailed paper representation
│   ├── CitationGraphDto.java             # Graph container (root, nodes, edges, truncated)
│   ├── CitationGraphNodeDto.java         # Node in citation graph (kind: root/reference/citation)
│   ├── CitationGraphEdgeDto.java         # Directed edge (sourceId, targetId, relationship)
│   ├── LibraryPaperDto.java              # Saved paper response DTO
│   ├── SavePaperRequest.java             # Request body to bookmark a paper
│   ├── UpdateLibraryPaperRequest.java    # Request body to update notes/tags/status
│   └── PageResponse.java                 # Generic paginated wrapper
├── exception/
│   ├── GlobalExceptionHandler.java       # Translates exceptions into RFC 9457 Problem Details
│   ├── PaperNotFoundException.java       # 404 when OpenAlex paper is not found
│   ├── LibraryPaperNotFoundException.java# 404 when saved paper is not found
│   └── UpstreamServiceException.java     # 502/429 when OpenAlex fails or throttles
├── graph/
│   ├── CitationGraphStore.java           # Interface for citation persistence
│   └── Neo4jCitationGraphStore.java      # Neo4j implementation (MERGE Paper, MERGE CITES)
├── library/
│   ├── ReadingStatus.java                # Enum: UNREAD, READING, COMPLETED
│   ├── SavedPaper.java                   # JPA Entity mapped to saved_papers table
│   └── SavedPaperRepository.java         # Spring Data JPA Repository
└── service/
    ├── PaperApiClient.java               # External API abstraction
    ├── PaperService.java                 # Search, metadata, and citation graph aggregation
    ├── PaperLibraryService.java          # Personal library business logic & transactions
    ├── SearchMode.java                   # Enum: KEYWORD ("search"), SEMANTIC ("default.search")
    └── openalex/
        ├── OpenAlexApiClient.java        # HTTP client with retry, exponential backoff, rate limit handling
        └── OpenAlexPaperMapper.java      # Reconstructs inverted abstracts, authors, and topics
```

---

### Controllers & REST Endpoints

1. **`PaperController`** (`/api/papers`):
   - `GET /api/papers/search?q={query}&mode={keyword|semantic}&page={page}&pageSize={pageSize}`
   - `GET /api/papers/{paperId}` (e.g. `W2741809807`)
   - `GET /api/papers/{paperId}/related?limit={limit}`
   - `GET /api/papers/{paperId}/references?page={page}&pageSize={pageSize}`
   - `GET /api/papers/{paperId}/citations?page={page}&pageSize={pageSize}`
   - `GET /api/papers/{paperId}/graph?referenceLimit={refLimit}&citationLimit={citLimit}`

2. **`LibraryController`** (`/api/library`):
   - `GET /api/library?status={status}&tag={tag}&q={query}`
   - `POST /api/library` (Body: `SavePaperRequest`)
   - `GET /api/library/{paperId}`
   - `PUT /api/library/{paperId}` (Body: `UpdateLibraryPaperRequest`)
   - `DELETE /api/library/{paperId}`

---

### Service Layer

- **`PaperService`**: Validates OpenAlex work identifiers (matching `W\d{1,20}`), orchestrates upstream calls, assembles citation graph nodes and directional edges, and delegates graph persistence to `CitationGraphStore`.
- **`PaperLibraryService`**: Manages personal paper records with `@Transactional` semantics. Handles upserting records, updating reading statuses, synchronizing tags (in `saved_paper_tags`), and filtering by status, tag, or title/author substring matches.

---

### External Ingestion Engine (OpenAlex)

- **`OpenAlexApiClient`**:
  - Communicates with OpenAlex's `/works` endpoints.
  - Implements bounded connect (`5s`) and read (`20s`) timeouts.
  - Features exponential backoff and retry policies for HTTP 429 (rate-limited) and 5xx server errors.
- **`OpenAlexPaperMapper`**:
  - OpenAlex stores abstracts as an **inverted index** (`abstract_inverted_index: { "word": [position_0, position_5] }`) to respect publisher copyrights. `OpenAlexPaperMapper` reconstructs the linear prose string deterministically.
  - Extracts topics, affiliations, landing page URLs, and open-access PDF links.

---

### Citation Graph Engine & Neo4j

- **Neighborhood Construction**: When `/api/papers/{id}/graph` is invoked:
  1. Root paper metadata is fetched.
  2. Up to `referenceLimit` (default 8) reference IDs are resolved into paper summaries.
  3. Up to `citationLimit` (default 8) citing works are queried via `cites:{paperId}` filter.
  4. Directed edges are built:
     - `root -> reference` (Kind: `reference`, edge label: `cites`)
     - `citation -> root` (Kind: `citation`, edge label: `cites`)
- **Fault-Tolerant Persistence**: `Neo4jCitationGraphStore` executes Cypher queries to `MERGE` nodes and `CREATE UNIQUE` / `MERGE` relationships. If Neo4j is offline or disabled, graph operations fail gracefully with a log warning while still returning the live graph to the client.

---

### Relational Persistence & PostgreSQL/H2

Schema migrations are managed by Flyway (`db/migration/V1__create_personal_library.sql`):

```sql
CREATE TABLE saved_papers (
    paper_id VARCHAR(64) PRIMARY KEY,
    title VARCHAR(1000) NOT NULL,
    authors TEXT NOT NULL,
    publication_year INTEGER,
    venue VARCHAR(500),
    citation_count INTEGER NOT NULL DEFAULT 0,
    external_url VARCHAR(2000),
    reading_status VARCHAR(32) NOT NULL DEFAULT 'UNREAD',
    notes TEXT,
    saved_at TIMESTAMP WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE TABLE saved_paper_tags (
    paper_id VARCHAR(64) NOT NULL REFERENCES saved_papers(paper_id) ON DELETE CASCADE,
    tag VARCHAR(64) NOT NULL,
    PRIMARY KEY (paper_id, tag)
);
```

---

### Error Handling & RFC 9457

The backend adheres to **RFC 9457 Problem Details for HTTP APIs**. Any validation error, missing resource, or upstream timeout yields a standard JSON payload:

```json
{
  "type": "about:blank",
  "title": "Not Found",
  "status": 404,
  "detail": "Paper W2741809807 was not found in the personal library.",
  "instance": "/api/library/W2741809807"
}
```

---

## 📱 Frontend Architecture & Components

### Frontend Technology Stack

- **Framework**: Flutter (Dart SDK `^3.12.2`)
- **Platforms Supported**: Web, Android, iOS, Windows, macOS, Linux
- **State Management**: `flutter_riverpod` (`^3.3.2`)
- **Routing**: `go_router` (`^17.3.0`)
- **HTTP Client**: `dio` (`^5.10.0`)
- **System Integrations**: `url_launcher` (`^6.3.2`) for opening external DOIs and PDF URLs

---

### Frontend Project Structure

```text
frontend/lib/
├── main.dart                                   # Application bootstrap & Theme setup
├── core/
│   ├── api_config.dart                         # Base URL configuration (environment or hosted)
│   ├── api_exception.dart                      # Client-side exception and error mapper
│   └── router.dart                             # GoRouter route declarations & redirects
├── features/
│   ├── home_screen.dart                        # Discovery hub & entry point
│   ├── search_screen.dart                      # Keyword/semantic search & paginated list
│   ├── bookmarks_screen.dart                   # Personal research library & workflow manager
│   ├── graph_screen.dart                       # Interactive visual citation explorer
│   ├── library/
│   │   └── data/
│   │       ├── library_models.dart             # LibraryPaper, ReadingStatus enum & mappings
│   │       └── library_repository.dart         # Riverpod provider & Dio HTTP client for library
│   └── papers/
│       ├── data/
│       │   ├── paper_models.dart               # PaperDetails, PaperSummary, CitationGraph models
│       │   └── paper_repository.dart           # Riverpod provider & Dio HTTP client for papers
│       └── presentation/
│           ├── paper_card.dart                 # Reusable paper summary card
│           └── paper_details_screen.dart       # Full metadata, references, citations & actions
```

---

### State Management & Dependency Injection

- **Riverpod Providers**:
  - `paperRepositoryProvider`: Injects singleton `PaperRepository` initialized with `Dio`.
  - `libraryRepositoryProvider`: Injects singleton `LibraryRepository` for library operations.
- **Async Handling**: Screens manage asynchronous lifecycles using `FutureBuilder` or `ConsumerStatefulWidget` methods with explicit loading indicators, error snackbars, and retry buttons.

---

### Navigation & Routing

Configured in `core/router.dart` with declarative GoRouter paths:

| Path | Destination Screen | Description |
| --- | --- | --- |
| `/` | Redirects to `/home` | Root landing redirect |
| `/home` | `HomeScreen` | Overview and quick action tiles |
| `/search` | `SearchScreen` | Academic paper search interface |
| `/library` | `BookmarksScreen` | Personal saved papers and reading tracker |
| `/bookmarks`| Redirects to `/library`| Alias for backward compatibility |
| `/papers/:paperId` | `PaperDetailsScreen` | Detailed view for paper ID (e.g. `W2741809807`) |
| `/graph` | `GraphScreen` | Empty state prompting search |
| `/graph/:paperId` | `GraphScreen` | Active visual citation graph for target paper |

---

### Screens & UI Features

#### 1. Home Screen (`HomeScreen`)
- Clean Material 3 landing dashboard.
- Highlights key features: Search, Interactive Graph, and Reading Workflow.
- Quick navigation buttons to jump directly into literature search.

#### 2. Search Screen (`SearchScreen`)
- Search bar supporting **Keyword** and **Semantic (Title/Abstract)** modes.
- Paginated results with previous/next pagination controls.
- Renders results using `PaperCard` widgets showing title, authors, venue, year, citation count, open access badges, and topics.
- Quick action to open paper details or view directly in the Citation Graph.

#### 3. Paper Details Screen (`PaperDetailsScreen`)
- Displays full reconstructed abstract, publication date, venue, citation metrics, and topic tags.
- Direct links to DOI and Publisher Landing Pages using `url_launcher`.
- **References** and **Citing Works** tabs with independent pagination.
- **Save to Library** modal: lets researchers assign an initial status (`To read`, `Reading`, `Read`), add custom research notes, and attach comma-separated tags.
- Direct shortcut to open the paper in the **Citation Explorer**.

#### 4. Citation Graph Screen (`GraphScreen`)
- Custom 2D canvas built with Flutter's `InteractiveViewer` and `CustomPaint`.
- **Direction-Aware Nodes**:
  - **Focus Paper** (Center): Primary paper under inspection.
  - **References** (Left column): Prior works referenced by the focus paper.
  - **Cited By** (Right column): Subsequent works that cited the focus paper.
- **Custom Edge Painter** (`_EdgePainter`): Draws directed arrows indicating citation direction (`A -> B` where A cites B).
- **Interactive Controls**:
  - Filter chips to toggle References and Citations on/off.
  - Zoom in (`+25%`), Zoom out (`-25%`), and Reset view buttons.
  - Selection bar: Tap any node to preview title, view full details, or click **Make focus** to re-center the graph on that paper.

#### 5. Research Library Screen (`BookmarksScreen`)
- Filter papers by Reading Workflow status using a `SegmentedButton`:
  - **All**
  - **To read** (`UNREAD`)
  - **Reading** (`READING`)
  - **Read** (`COMPLETED`)
- Real-time text search across saved titles, authors, and notes.
- In-place editing of notes and tags via dialog.
- Single-click dropdown to advance reading status.
- Direct metadata refresh from OpenAlex to sync latest citation metrics.

---

## 🔄 End-to-End Request Lifecycles

### 1. Literature Search Flow
```text
User types query in Flutter UI
  │
  ├─> Dio GET /api/papers/search?q=transformer&mode=keyword&page=1&pageSize=10
  │     │
  │     └─> PaperController.search()
  │           │
  │           └─> OpenAlexApiClient.search()
  │                 │
  │                 ├─> HTTP GET https://api.openalex.org/works?search=transformer...
  │                 │
  │                 └─> OpenAlexPaperMapper: parses inverted abstract & authors
  │
  └─< Receives PageResponse<PaperSummaryDto> -> Renders PaperCard list
```

### 2. Visual Citation Exploration Flow
```text
User clicks "Explore graph" on Paper W2741809807
  │
  ├─> GoRouter navigates to /graph/W2741809807
  │     │
  │     └─> Dio GET /api/papers/W2741809807/graph?referenceLimit=8&citationLimit=8
  │           │
  │           └─> PaperService.getCitationGraph()
  │                 │
  │                 ├─> Fetches root paper metadata
  │                 ├─> Resolves top 8 referenced papers
  │                 ├─> Queries top 8 citing papers via cites:W2741809807
  │                 ├─> Assembles directed edges (cites) & node layout positions
  │                 │
  │                 └─> (Async) Neo4jCitationGraphStore.save(graph) [Best effort]
  │
  └─< Receives CitationGraphDto -> Renders Interactive Canvas with _EdgePainter
```

### 3. Personal Library Management Flow
```text
User saves paper to library with status "READING", note "Important attention paper", tag "nlp"
  │
  ├─> Dio POST /api/library
  │     │
  │     └─> LibraryController.save()
  │           │
  │           └─> PaperLibraryService.save()
  │                 │
  │                 └─> SavedPaperRepository.save(SavedPaper)
  │                       │
  │                       └─> Inserts/Updates PostgreSQL saved_papers & saved_paper_tags
  │
  └─< Receives LibraryPaperDto -> Updates UI state across library and details screens
```

---

## 📡 API Reference

### Paper Endpoints

| Method | Endpoint | Query Parameters | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/papers/search` | `q` (string), `mode` (`keyword` \| `semantic`), `page` (int), `pageSize` (int) | Searches academic papers from OpenAlex. |
| `GET` | `/api/papers/{paperId}` | *None* | Returns full paper details including abstract and topics. |
| `GET` | `/api/papers/{paperId}/related` | `limit` (int, default 10) | Returns related papers identified by OpenAlex. |
| `GET` | `/api/papers/{paperId}/references` | `page` (int), `pageSize` (int) | Paginated list of papers referenced by this work. |
| `GET` | `/api/papers/{paperId}/citations` | `page` (int), `pageSize` (int) | Paginated list of works that cite this paper. |
| `GET` | `/api/papers/{paperId}/graph` | `references` (int, default 12), `citations` (int, default 12) | Returns citation neighborhood with nodes and directed edges. |

### Library Endpoints

| Method | Endpoint | Request Body | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/library` | *None* (Query: `status`, `tag`, `q`) | Lists saved papers with optional workflow filters. |
| `POST` | `/api/library` | `SavePaperRequest` JSON | Saves or updates a paper in the library. |
| `GET` | `/api/library/suggestions` | *None* (Query: `limit`, default 10 per kind) | Papers missing from the library that at least two saved papers cite, or recent ones citing at least two of them, each with the saved papers it is linked to. |
| `GET` | `/api/library/{paperId}` | *None* | Retrieves a specific saved paper by ID. |
| `PUT` | `/api/library/{paperId}` | `UpdateLibraryPaperRequest` JSON | Updates reading status, notes, and tags. |
| `DELETE`| `/api/library/{paperId}` | *None* | Removes a paper from the personal library. |

---

## 🔧 Configuration & Environment Variables

Backend settings can be configured via environment variables or a `backend/.env` file:

| Variable | Purpose | Default Value | Required? |
| :--- | :--- | :--- | :--- |
| `SERVER_PORT` | Local backend HTTP port | `8081` | No |
| `SPRING_PROFILES_ACTIVE` | Active Spring profile (`local`, `production`) | `local` | No |
| `DB_URL` | PostgreSQL JDBC connection URL | `jdbc:postgresql://localhost:5432/paperrabbit_db` | In production |
| `DB_USERNAME` | PostgreSQL database user | `paper_rabbit` | In production |
| `DB_PASSWORD` | PostgreSQL database password | *(empty)* | In production |
| `NEO4J_URI` | Neo4j Bolt connection URI | `bolt://localhost:7687` | If Neo4j enabled |
| `NEO4J_USERNAME` | Neo4j user | `neo4j` | If Neo4j enabled |
| `NEO4J_PASSWORD` | Neo4j password | *(empty)* | If Neo4j enabled |
| `GRAPH_PERSISTENCE_ENABLED` | Enable persisting graph nodes/edges to Neo4j | `false` | No |
| `OPENALEX_BASE_URL` | Base URL for OpenAlex API | `https://api.openalex.org` | No |
| `OPENALEX_API_KEY` | Optional OpenAlex Bearer API token | *(empty)* | Recommended for high volume |
| `OPENALEX_CONNECT_TIMEOUT`| Upstream connection timeout | `5s` | No |
| `OPENALEX_READ_TIMEOUT` | Upstream read timeout | `20s` | No |
| `OPENALEX_MAX_ATTEMPTS` | Maximum retry attempts on 429/5xx | `3` | No |
| `OPENALEX_INITIAL_BACKOFF`| Initial delay before retry | `250ms` | No |
| `APP_ALLOWED_ORIGINS` | CORS allowed browser origins | `http://localhost:3000,http://localhost:8081` | No |

---

## 🚀 Local Development Setup

### Prerequisites

- **Java Development Kit (JDK)**: Version 21 or newer.
- **Flutter SDK**: Version compatible with Dart `^3.12.2`.
- **Docker / Docker Compose** (Optional): Only needed if running local PostgreSQL and Neo4j containers.

---

### 1. Start the Backend

The default `local` profile uses an embedded, file-backed **H2 database** (stored in `backend/.data/`) and requires no external Docker services:

**Windows (PowerShell)**:
```powershell
Set-Location backend
.\mvnw.cmd spring-boot:run
```

**macOS / Linux**:
```bash
cd backend
./mvnw spring-boot:run
```

Once started:
- **API Base**: `http://localhost:8081/api`
- **Swagger UI**: `http://localhost:8081/swagger-ui.html`
- **OpenAPI JSON Docs**: `http://localhost:8081/api-docs`
- **Actuator Health Check**: `http://localhost:8081/actuator/health`

*(Note: Port 8081 is configured by default to avoid conflicts with Oracle Database or default services on port 8080).*

---

### 2. Start the Frontend (Flutter)

In a separate terminal:

**Windows (PowerShell)**:
```powershell
Set-Location frontend
flutter pub get
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8081
```

**Mobile Emulator (Android)**:
```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081
```

*(If `--dart-define=API_BASE_URL` is omitted, the frontend automatically defaults to the hosted AWS API at `https://13-206-135-111.sslip.io`).*

---

### 3. Optional: Running with Docker Compose (Postgres + Neo4j)

To test against production-grade PostgreSQL and Neo4j locally:

1. Copy `.env.example` to `backend/.env` and supply passwords.
2. Spin up the containers:
   ```bash
   docker compose up -d
   ```
3. Run the backend with the production profile:
   ```powershell
   $env:SPRING_PROFILES_ACTIVE="production"
   .\mvnw.cmd spring-boot:run
   ```

---

## 🧪 Testing & Quality Assurance

### Backend Automated Test Suite

Runs Flyway migrations on H2, validates JPA entities, mocks external OpenAlex JSON payloads, tests citation graph assembly, and validates error translations:

```powershell
Set-Location backend
.\mvnw.cmd test
```

### Frontend Static Analysis & Unit Tests

```powershell
Set-Location frontend
flutter analyze
flutter test
flutter build web --release
```

---

## ☁ Hosted Deployment

The backend runs on **AWS in Mumbai (`ap-south-1`)**. The scripts that create and update it are in [`deploy/aws/`](deploy/aws/).

```text
Flutter app ──HTTPS──▶ EC2 t3.micro (Amazon Linux 2023, Elastic IP)
                        ├─ Caddy: automatic Let's Encrypt HTTPS for <ip>.sslip.io
                        └─ Docker: Spring Boot API (backend/Dockerfile)
                                │  PostgreSQL over TLS, port 5432
                                ▼
                       RDS PostgreSQL db.t4g.micro (private, encrypted, 7-day backups)
```

- **Security**: the database is not publicly reachable. Its security group only accepts the API server's security group. The DB password is generated at setup and stored only in SSM Parameter Store as a `SecureString`. The server reads it through its IAM role. No SSH port is open; administration goes through SSM Session Manager.
- **Create**: `bash deploy/aws/create.sh` (one-off, about 15 minutes).
- **Update after a push to `main`**: `bash deploy/aws/redeploy.sh` pulls the latest code on the server, rebuilds the image and restarts the containers.
- **Cost**: about $31/month on demand (EC2 ~$8, RDS ~$15, storage ~$3.50, public IPv4 ~$3.65).

`render.yaml` is kept for the earlier free Render deployment.

---

## 🗺 Future Roadmap

- 🧠 **Vector Search & ML Embeddings**: Integration of SPECTER2 document embeddings with PostgreSQL `pgvector` for semantic similarity exploration.
- 🕸 **Graph-Based Paper Recommendations**: Offline Node2Vec graph embeddings over Neo4j citation subgraphs to recommend structural neighbors.
- 📄 **PDF Extraction & In-App Reader**: Direct PDF document rendering with section-aware highlighting and annotation tools.
- 🌐 **Multi-Hop Graph Traversal**: Deep 2-hop / 3-hop graph expansion with client-side clustering and community detection.
- 🔗 **Hybrid Website + App**: A companion website that works with the app, so researchers can use the papers they find to add citations and build reference lists.

---

## 📄 License

All rights reserved by the repository owner. An open-source license will be designated in a future release.
