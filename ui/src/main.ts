import { createApp } from "vue";
import App from "./App.vue";
import { router } from "./router";
import "./styles/index.css";
import "./styles/messages.css";

createApp(App).use(router).mount("#app");
