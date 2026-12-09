import { createRouter, createWebHashHistory } from "vue-router";
import {
  backendHomeNav,
  backendNav,
  docsSlugs,
  homeNav,
  iaLabels,
} from "../components/nav/navConfig";
import { useAuth } from "../composables/useAuth";
import BackendHomePage from "../views/backend/home/BackendHomePage.vue";
import MarketsPage from "../views/backend/markets/MarketsPage.vue";
import WatchlistPage from "../views/backend/watchlist/WatchlistPage.vue";
import BackendStubPage from "../views/backend/BackendStubPage.vue";
import DocsArticlePage from "../views/portal/docs/DocsArticlePage.vue";
import DocsCatalogPage from "../views/portal/docs/DocsCatalogPage.vue";
import HomePage from "../views/portal/home/HomePage.vue";

const portalDocRoutes = docsSlugs.map((slug) => ({
  path: `/${slug}`,
  name: slug,
  component: DocsCatalogPage,
  meta: { title: iaLabels[slug] || slug, shell: "portal" },
}));

const backendPageByRoute: Record<string, typeof BackendStubPage> = {
  "backend-watchlist": WatchlistPage,
  "backend-markets": MarketsPage,
};

/** Fixed backend menus (§12) — paths from navConfig, never docs/<slug>. */
const backendStubRoutes = backendNav.map((item) => {
  const name = item.routeName || item.slug;
  return {
    path: item.path || `/backend/${item.slug.replace(/^backend-/, "")}`,
    name,
    component: backendPageByRoute[name] || BackendStubPage,
    meta: {
      title: item.label,
      shell: "backend",
      requiresAuth: true,
    },
  };
});

export const router = createRouter({
  history: createWebHashHistory(),
  routes: [
    { path: "/", redirect: { name: homeNav.slug } },
    {
      path: `/${homeNav.slug}`,
      name: homeNav.slug,
      component: HomePage,
      meta: { title: homeNav.label, shell: "portal" },
    },
    {
      path: "/backend/home",
      name: backendHomeNav.routeName || "backend-home",
      component: BackendHomePage,
      meta: { title: "量化平台演示", shell: "backend", requiresAuth: true },
    },
    // Bookmarks to the retired「数据」menu land on 行情.
    {
      path: "/backend/data",
      redirect: { name: "backend-markets" },
    },
    ...backendStubRoutes,
    ...portalDocRoutes,
    {
      path: "/:slug/:name",
      name: "docs-article",
      component: DocsArticlePage,
      meta: { title: "文档", shell: "portal" },
      beforeEnter(to) {
        const slug = String(to.params.slug || "");
        if (!docsSlugs.includes(slug)) return { name: homeNav.slug };
        return true;
      },
    },
    { path: "/:pathMatch(.*)*", redirect: { name: homeNav.slug } },
  ],
  scrollBehavior(to) {
    // Docs section jumps use ?s=…; DocsArticlePage scrolls itself.
    if (to.query.s) return false;
    return { top: 0 };
  },
});

router.beforeEach((to) => {
  if (!to.meta.requiresAuth) return true;
  const { isSignedIn, openAuth } = useAuth();
  if (isSignedIn.value) return true;
  // Guest hit a backend URL (e.g. pasted hash): after login, stay in this tab on that route.
  const hash = to.fullPath.startsWith("/") ? to.fullPath : `/${to.fullPath}`;
  openAuth("login", { continue: { kind: "backend_route", hash } });
  return { name: homeNav.slug };
});
