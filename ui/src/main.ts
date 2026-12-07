import { createApp } from 'vue'
import { createPinia } from 'pinia'
import VxeUITable from 'vxe-table'
import 'vxe-table/lib/style.css'
import App from './app/App.vue'
import { router } from './app/router'
import './app/styles.css'
import './styles/vxe-compact.css'
import { useThemeStore } from './stores/theme'

const app = createApp(App)
const pinia = createPinia()
app.use(pinia)
app.use(router)
app.use(VxeUITable)
useThemeStore(pinia)
app.mount('#app')
