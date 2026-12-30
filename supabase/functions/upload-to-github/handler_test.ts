import { type Deps, handle } from "./handler.ts";

const SUBJECT = "00000000-0000-0000-0000-000000000011";

// Supabase و GitHub وهميان: يسجلان ما طُلب منهما
function setup(role: string, { year = 1, insertFails = false } = {}) {
  const calls: string[] = [];
  const rows: Record<string, unknown> = {
    profiles: { role, department_id: 1, year_number: year },
    subjects: { department_id: 1, year_number: 1 },
  };
  const deps = {
    repo: "o/r",
    token: "t",
    client: () => ({
      auth: { getUser: () => Promise.resolve({ data: { user: role ? { id: "u" } : null } }) },
      from: (table: string) => {
        let inserted: Record<string, unknown> | undefined;
        const query = {
          select: () => query,
          eq: () => query,
          insert: (v: Record<string, unknown>) => (inserted = v, query),
          maybeSingle: () => Promise.resolve({ data: rows[table] }),
          single: () =>
            Promise.resolve(
              inserted
                ? { data: insertFails ? null : inserted, error: insertFails ? {} : null }
                : { data: rows[table] },
            ),
        };
        return query;
      },
    }),
    fetch: (url: string, init: RequestInit) => {
      calls.push(`${init.method ?? "GET"} ${url}`);
      return Promise.resolve(Response.json({
        id: 7,
        url: "https://api.github.com/asset/9",
        browser_download_url: "https://github.com/o/r/releases/download/x/y.pdf",
      }));
    },
  } as unknown as Deps;
  return { deps, calls };
}

function request(query: string, content = "%PDF-1.7 test", length?: number) {
  const body = new TextEncoder().encode(content);
  return new Request(`http://x/upload?${query}`, {
    method: "POST",
    body,
    headers: { Authorization: "Bearer jwt", "Content-Length": String(length ?? body.length) },
  });
}

const FILE = `kind=file&subject_id=${SUBJECT}&section=theory&title=محاضرة`;

async function expectStatus(status: number, deps: Deps, req: Request) {
  const res = await handle(req, deps);
  const text = await res.text();
  if (res.status !== status) throw new Error(`expected ${status}, got ${res.status}: ${text}`);
}

Deno.test("supervisor uploads a PDF", async () => {
  const { deps, calls } = setup("supervisor");
  await expectStatus(201, deps, request(FILE));
  if (!calls.some((c) => c.includes("uploads.github.com"))) throw new Error("no upload");
});

Deno.test("rejections never reach GitHub", async () => {
  const cases: [number, ReturnType<typeof setup>, Request][] = [
    [401, setup(""), request(FILE)],
    [403, setup("student"), request(FILE)],
    [403, setup("supervisor", { year: 2 }), request(FILE)],
    [403, setup("activities_admin"), request(FILE)],
    [403, setup("supervisor"), request("kind=poster", "RIFF0000WEBP")],
    [400, setup("owner"), request("kind=file&subject_id=../x&section=theory&title=a")],
    [415, setup("owner"), request(FILE, "<html>")],
    [413, setup("activities_admin"), request("kind=poster", "RIFF0000WEBP", 900_000)],
  ];
  for (const [status, { deps, calls }, req] of cases) {
    await expectStatus(status, deps, req);
    if (calls.length) throw new Error(`GitHub called for ${status}`);
  }
});

Deno.test("activities admin uploads a poster", async () => {
  await expectStatus(201, setup("activities_admin").deps, request("kind=poster", "RIFF0000WEBP"));
});

Deno.test("asset is removed when the database insert fails", async () => {
  const { deps, calls } = setup("owner", { insertFails: true });
  await expectStatus(500, deps, request(FILE));
  if (!calls.includes("DELETE https://api.github.com/asset/9")) throw new Error("orphan asset");
});
