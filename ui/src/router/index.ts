import { createRouter, createWebHashHistory } from "vue-router";
import {
  backendHomeNav,
  backendNav,
  docsSlugs,
  homeNav,
  iaLabels,
} from "../components/nav/navConfig";
import { useAuth } from "../composables/useAuth";
import BackendHomePage from "../pages/BackendHomePage.vue";
import BackendMarketsPage from "../pages/BackendMarketsPage.vue";
import BackendStubPage from "../pages/BackendStubPage.vue";
import DocsArticlePage from "../pages/DocsArticlePage.vue";
import DocsCatalogPage from "../pages/DocsCatalogPage.vue";
import HomePage from "../pages/HomePage.vue";

const portalDocRoutes = docsSlugs.map((slug) => ({
  path: `/${slug}`,
  name: slug,
  component: DocsCatalogPage,
  meta: { title: iaLabels[slug] || slug, shell: "portal" },
}));

const MARKETS_ROUTE = "backend-markets";

/** Fixed backend menus (§12) — paths from navConfig, never docs/<slug>. */
const backendStubRoutes = backendNav
  .filter((item) => (item.routeName || item.slug) !== MARKETS_ROUTE)
  .map((item) => ({
    path: item.path || `/backend/${item.slug.replace(/^backend-/, "")}`,
    name: item.routeName || item.slug,
    component: BackendStubPage,
    meta: {
      title: item.label,
      shell: "backend",
      requiresAuth: true,
    },
  }));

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
    {
      path: "/backend/markets",
      name: MARKETS_ROUTE,
      component: BackendMarketsPage,
      meta: { title: "行情", shell: "backend", requiresAuth: true },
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
  scrollBehavior() {
    return { top: 0 };
  },
});

router.beforeEach((to) => {
  if (!to.meta.requiresAuth) return true;
  const { isSignedIn, openAuth } = useAuth();
  if (isSignedIn.value) return true;
  openAuth("login");
  return { name: homeNav.slug };
});
