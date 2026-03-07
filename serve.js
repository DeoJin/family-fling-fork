import { serve } from "bun";
import { join } from "path";

const PORT = process.env.PORT || 4200;
const ROOT = import.meta.dir;
const DIST = join(ROOT, "dist");

serve({
  port: PORT,
  async fetch(req) {
    const url = new URL(req.url);
    const pathname = url.pathname === "/" ? "/index.html" : url.pathname;

    // Try dist/ first (built HTML, JS, CSS bundles)
    const distFile = Bun.file(join(DIST, pathname));
    if (await distFile.exists()) return new Response(distFile);

    // Then project root (data/, css/ — static assets)
    const rootFile = Bun.file(join(ROOT, pathname));
    if (await rootFile.exists()) return new Response(rootFile);

    // SPA fallback
    return new Response(Bun.file(join(DIST, "index.html")));
  },
});

console.log(`Family Fling serving on port ${PORT}`);
