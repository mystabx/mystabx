import { createRouter, createWebHashHistory } from "vue-router";
import { browseNav, homeNav, learnNav } from "../components/nav/navConfig";
import HomePage from "../pages/HomePage.vue";
import PlaceholderPage from "../pages/PlaceholderPage.vue";

const placeholderRoutes = [...browseNav, ...learnNav.filter((n) => !n.later)].map((item) => ({
  path: `/${item.slug}`,
  name: item.slug,
  component: PlaceholderPage,
  meta: { title: item.label },
}));

export const router = createRouter({
  history: createWebHashHistory(),
  routes: [
    { path: "/", redirect: { name: homeNav.slug } },
    {
      path: `/${homeNav.slug}`,
      name: homeNav.slug,
      component: HomePage,
      meta: { title: homeNav.label },
    },
    ...placeholderRoutes,
    { path: "/:pathMatch(.*)*", redirect: { name: homeNav.slug } },
  ],
  scrollBehavior() {
    return { top: 0 };
  },
});
