import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

export interface Deps {
  client: (authorization: string) => SupabaseClient; // عميل بصلاحيات المستخدم (RLS)
  fetch: typeof fetch;
  repo: string; // owner/name
  token: string;
}

const LIMITS = {
  file: { max: 50 * 1024 * 1024, ext: "pdf", mime: "application/pdf" },
  poster: { max: 200 * 1024, ext: "webp", mime: "image/webp" },
} as const;
const POSTER_ROLES = ["owner", "admin", "initiatives_admin", "activities_admin"];
const SECTIONS = ["theory", "practical", "exams"];
const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

class HttpError extends Error {
  constructor(readonly status: number, message: string) {
    super(message);
  }
}

const json = (status: number, body: unknown) => Response.json(body, { status });

function hasSignature(b: Uint8Array, kind: keyof typeof LIMITS): boolean {
  const at = (offset: number, text: string) =>
    [...text].every((c, i) => b[offset + i] === c.charCodeAt(0));
  return kind === "file" ? at(0, "%PDF-") : at(0, "RIFF") && at(8, "WEBP");
}

async function github(deps: Deps, url: string, init: RequestInit = {}) {
  return await deps.fetch(url, {
    ...init,
    headers: {
      Authorization: `Bearer ${deps.token}`,
      Accept: "application/vnd.github+json",
      "X-GitHub-Api-Version": "2022-11-28",
      "User-Agent": "college-app",
      ...init.headers,
    },
  });
}

// إصدار لكل مادة (أو لكل شهر للبوسترات) لأن GitHub يحدّ عدد ملفات الإصدار بـ 1000
async function releaseId(deps: Deps, tag: string): Promise<number> {
  const base = `https://api.github.com/repos/${deps.repo}/releases`;
  let res = await github(deps, `${base}/tags/${tag}`);
  if (res.status === 404) {
    res = await github(deps, base, { method: "POST", body: JSON.stringify({ tag_name: tag, name: tag }) });
    // 422: طلب آخر أنشأ الإصدار في اللحظة نفسها
    if (res.status === 422) res = await github(deps, `${base}/tags/${tag}`);
  }
  if (!res.ok) throw new HttpError(502, "تعذر الوصول إلى GitHub");
  return (await res.json()).id;
}

async function upload(req: Request, deps: Deps): Promise<Response> {
  if (req.method !== "POST") throw new HttpError(405, "POST فقط");

  const authorization = req.headers.get("Authorization") ?? "";
  const supabase = deps.client(authorization);
  const { data: auth } = await supabase.auth.getUser(authorization.replace(/^Bearer /i, ""));
  if (!auth.user) throw new HttpError(401, "سجّل الدخول أولاً");

  // الدور من قاعدة البيانات لا من الرمز، فيسري سحب الصلاحية فوراً
  const { data: me } = await supabase.from("profiles")
    .select("role, department_id, year_number").eq("user_id", auth.user.id).single();
  if (!me || me.role === "student") throw new HttpError(403, "لا تملك صلاحية الرفع");

  const q = new URL(req.url).searchParams;
  const kind = q.get("kind");
  if (kind !== "file" && kind !== "poster") throw new HttpError(400, "kind غير صالح");

  const subjectId = q.get("subject_id") ?? "";
  const section = q.get("section") ?? "";
  const title = (q.get("title") ?? "").trim();
  const groups = q.get("group_ids")?.split(",") ?? null;

  if (kind === "poster") {
    if (!POSTER_ROLES.includes(me.role)) throw new HttpError(403, "لا تملك صلاحية رفع البوسترات");
  } else {
    if (!UUID.test(subjectId) || !SECTIONS.includes(section) || !title || title.length > 200 ||
        groups?.some((g) => !UUID.test(g))) {
      throw new HttpError(400, "بيانات الملف ناقصة أو غير صالحة");
    }
    const { data: subject } = await supabase.from("subjects")
      .select("department_id, year_number").eq("id", subjectId).maybeSingle();
    const manages = subject && (
      me.role === "owner" ||
      (me.role === "admin" && subject.department_id === me.department_id) ||
      (me.role === "supervisor" && subject.department_id === me.department_id &&
        subject.year_number === me.year_number)
    );
    if (!manages) throw new HttpError(403, "هذه المادة ليست ضمن صلاحياتك");
    if (groups) {
      const { data } = await supabase.from("subject_groups")
        .select("id").eq("subject_id", subjectId).in("id", groups);
      if (data?.length !== new Set(groups).size) throw new HttpError(400, "فئة لا تتبع هذه المادة");
    }
  }

  const { max, ext, mime } = LIMITS[kind];
  const declared = Number(req.headers.get("Content-Length"));
  if (!declared) throw new HttpError(411, "حجم الملف غير معروف");
  if (declared > max) throw new HttpError(413, "الملف أكبر من الحد المسموح");
  const bytes = new Uint8Array(await req.arrayBuffer());
  if (bytes.length > max) throw new HttpError(413, "الملف أكبر من الحد المسموح");
  if (!hasSignature(bytes, kind)) throw new HttpError(415, `المطلوب ملف ${ext.toUpperCase()}`);

  const tag = kind === "file" ? `files-${subjectId}` : `posters-${new Date().toISOString().slice(0, 7)}`;
  // اسم عشوائي: GitHub يشوّه الأسماء العربية، والعنوان محفوظ في القاعدة
  const name = `${crypto.randomUUID()}.${ext}`;
  const res = await github(
    deps,
    `https://uploads.github.com/repos/${deps.repo}/releases/${await releaseId(deps, tag)}/assets?name=${name}`,
    { method: "POST", headers: { "Content-Type": mime }, body: bytes },
  );
  if (!res.ok) throw new HttpError(502, "فشل الرفع إلى GitHub");
  const asset = await res.json();

  if (kind === "poster") return json(201, { url: asset.browser_download_url });

  const { data: row, error } = await supabase.from("files").insert({
    subject_id: subjectId,
    section,
    title,
    file_url: asset.browser_download_url,
    size_mb: Number((bytes.length / 1048576).toFixed(2)),
    target_group_ids: groups,
  }).select().single();
  if (error) {
    // لا نترك ملفاً يتيماً على GitHub
    await github(deps, asset.url, { method: "DELETE" });
    throw new HttpError(500, "تعذر حفظ الملف");
  }
  return json(201, { url: row.file_url, file: row });
}

export async function handle(req: Request, deps: Deps): Promise<Response> {
  try {
    return await upload(req, deps);
  } catch (e) {
    if (e instanceof HttpError) return json(e.status, { error: e.message });
    console.error(e);
    return json(500, { error: "خطأ غير متوقع" });
  }
}
