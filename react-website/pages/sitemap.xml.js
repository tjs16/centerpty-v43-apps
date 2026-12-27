// /sitemap.xml (QA HS-RW-106 / 108): the site's main pages plus the active
// rental vehicles and providers. No-Index items are left out. Built on
// request and cached for an hour. Plus the two owner-scoped stores
// (Star Perfume 21, PRYNA FOOD 11) and their product pages.

const STATIC_PATHS = [
  "/",
  "/home",
  "/about-us",
  "/help-and-support",
  "/privacy-policy",
  "/terms-and-conditions",
  "/refund-policy",
  "/cancellation-policy",
  "/shipping-policy",
];
const PAGE_SIZE = 50;
const MAX_PAGES = 40;

const escapeXml = (value) =>
  String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");

const content = (body) => body?.content ?? body;
const isNoIndex = (item) => Number(item?.meta_data?.meta_index) === 0;

const getJson = async (url, headers) => {
  try {
    const res = await fetch(url, { headers });
    return res.ok ? content(await res.json()) : null;
  } catch {
    return null;
  }
};

// Every page of a paginated list ({ data, pagination }).
const getAll = async (url, headers) => {
  const items = [];
  for (let page = 1; page <= MAX_PAGES; page += 1) {
    const sep = url.includes("?") ? "&" : "?";
    const body = await getJson(
      `${url}${sep}offset=${page}&limit=${PAGE_SIZE}`,
      headers
    );
    const rows = Array.isArray(body?.data) ? body.data : [];
    items.push(...rows);
    const last = Number(body?.pagination?.last_page) || 1;
    if (!rows.length || page >= last) break;
  }
  return items;
};

const rentalPaths = async (baseUrl, headers) => {
  const config = await getJson(`${baseUrl}/api/v1/config`, headers);
  const lat = config?.default_location?.lat;
  const lng = config?.default_location?.lng;
  if (lat == null || lng == null) return [];
  const zone = await getJson(
    `${baseUrl}/api/v1/config/get-zone-id?lat=${lat}&lng=${lng}`,
    headers
  );
  if (!zone?.zone_id) return [];
  const zoned = { ...headers, zoneId: zone.zone_id };
  const modules = await getJson(`${baseUrl}/api/v1/module`, zoned);
  const list = Array.isArray(modules) ? modules : modules?.data ?? [];
  const rental = list.find((m) => m?.module_type === "rental");
  if (!rental) return [];
  const rentalHeaders = {
    ...zoned,
    moduleId: String(rental.id),
    module_id: String(rental.id),
  };
  const [vehicles, providers] = await Promise.all([
    getAll(
      `${baseUrl}/api/v1/rental/vehicle/search?driven_by=any`,
      rentalHeaders
    ),
    getAll(`${baseUrl}/api/v1/rental/provider/latest`, rentalHeaders),
  ]);
  return [
    ...vehicles
      .filter((v) => (v?.slug || v?.id) && !isNoIndex(v))
      .map((v) => `/rental/vehicle/${v.slug || v.id}`),
    ...providers
      .filter((p) => (p?.slug || p?.id) && !isNoIndex(p))
      .map((p) => `/rental/provider/${p.slug || p.id}`),
  ];
};


// Owner scope (27 Dec 2026): only these two stores contribute product
// pages. The customer store-items endpoint already applies the
// storefront visibility rules (active store/items/categories), so its
// rows are exactly the pages customers can open. moduleId/zoneId are
// each store's own values from its store details (both store 21 Star
// Perfume and store 11 PRYNA FOOD: module 3, zone 4).
const SITEMAP_STORES = [
  { id: 21, moduleId: "3", zoneId: 4 }, // Star Perfume (Shop)
  { id: 11, moduleId: "3", zoneId: 4 }, // PRYNA FOOD
];

const storeItemPaths = async (baseUrl, headers, store) => {
  const storeHeaders = {
    ...headers,
    zoneid: JSON.stringify([store.zoneId]),
    moduleId: store.moduleId,
  };
  const paths = [`/store/${store.id}`];
  const seen = new Set();
  for (let page = 1; page <= MAX_PAGES; page += 1) {
    const body = await getJson(
      `${baseUrl}/api/v1/store-categories/items?store_id=${store.id}&offset=${page}&limit=${PAGE_SIZE}`,
      storeHeaders
    );
    if (!body) break;
    let rows = [];
    if (Array.isArray(body.products)) rows = body.products;
    else if (body.category_wise_items)
      Object.values(body.category_wise_items).forEach((bucket) => {
        if (Array.isArray(bucket)) rows.push(...bucket);
      });
    else if (Array.isArray(body.data)) rows = body.data;
    for (const item of rows) {
      if (item?.id != null && !seen.has(item.id) && !isNoIndex(item)) {
        seen.add(item.id);
        paths.push(`/product/${item.id}`);
      }
    }
    const last = Number(body.pagination?.last_page) || 0;
    if (!rows.length || rows.length < PAGE_SIZE || (last && page >= last))
      break;
  }
  return paths;
};

export const getServerSideProps = async ({ res }) => {
  const baseUrl = (process.env.NEXT_PUBLIC_BASE_URL || "").replace(/\/+$/, "");
  const site = (
    process.env.NEXT_PUBLIC_SITE_URL ||
    process.env.NEXT_CLIENT_HOST_URL ||
    ""
  ).replace(/\/+$/, "");
  const headers = {
    "X-software-id": 33571750,
    "X-server": "server",
    origin: process.env.NEXT_CLIENT_HOST_URL,
  };

  const dynamic = baseUrl ? await rentalPaths(baseUrl, headers) : [];
  const storePaths = baseUrl
    ? (
        await Promise.all(
          SITEMAP_STORES.map((store) =>
            storeItemPaths(baseUrl, headers, store).catch(() => [
              `/store/${store.id}`,
            ])
          )
        )
      ).flat()
    : [];
  const paths = [...new Set([...STATIC_PATHS, ...dynamic, ...storePaths])];
  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${paths
  .map((path) => `  <url><loc>${escapeXml(`${site}${path}`)}</loc></url>`)
  .join("\n")}
</urlset>`;

  res.setHeader("Content-Type", "application/xml; charset=utf-8");
  res.setHeader(
    "Cache-Control",
    "public, s-maxage=3600, stale-while-revalidate=86400"
  );
  res.write(xml);
  res.end();
  return { props: {} };
};

const Sitemap = () => null;
export default Sitemap;
