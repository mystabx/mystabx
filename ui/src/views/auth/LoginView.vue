<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useThemeStore } from '@/stores/theme'
import '@/styles/auth-base.css'
import '@/styles/auth-page.css'

const auth = useAuthStore()
const theme = useThemeStore()
const router = useRouter()
const route = useRoute()
const username = ref('owner')
const password = ref('')
const showPassword = ref(false)
const loading = ref(false)

/** Designed wordmarks (transparent PNG). light→dark surfaces, dark→light surfaces. */
const brandWordmark = '/brand/wordmark-light.png'
const formWordmark = computed(() =>
  theme.theme === 'dark' ? '/brand/wordmark-light.png' : '/brand/wordmark-dark.png',
)

async function onSubmit() {
  loading.value = true
  try {
    const ok = auth.login(username.value.trim(), password.value, true)
    if (!ok) return
    const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : '/workbench'
    await router.replace(redirect)
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="auth-page">
    <section class="brand-panel">
      <div class="brand-panel-inner">
        <header class="brand-header">
          <div class="brand-logo-row">
            <img :src="brandWordmark" class="brand-wordmark" alt="mystabx" />
          </div>
        </header>

        <div class="hero-copy">
          <p class="eyebrow">期货量化交易平台</p>
          <h1>让行情<span class="gradient-text">看得清</span><br />让策略<span class="gradient-text">跑得稳</span></h1>
          <p class="subtitle">
            面向商品期货的本地量化平台：CTP 行情与交易同进程，一份策略跑通回测与实盘，风控独立于策略与界面。
          </p>
          <ul class="brand-tags">
            <li>行情接入</li>
            <li>策略回测</li>
            <li>模拟交易</li>
            <li>风控护栏</li>
          </ul>
        </div>

        <ul class="feature-list">
          <li class="feature-card">
            <span class="feature-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="4" width="18" height="12" rx="2" />
                <path d="M8 20h8M12 16v4" />
              </svg>
            </span>
            <div class="feature-copy">
              <strong>行情与交易同进程</strong>
              <span>CTP 行情、下单、回报与持仓资金都在核心进程内，回调线程只投递事件、不阻塞。</span>
            </div>
          </li>
          <li class="feature-card">
            <span class="feature-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">
                <path d="M3 17l5-5 4 3 6-7" />
                <path d="M3 21h18" />
              </svg>
            </span>
            <div class="feature-copy">
              <strong>策略回测与实盘同源</strong>
              <span>回测和实盘共用一份策略实现与订单状态机，只替换数据源和执行器。</span>
            </div>
          </li>
          <li class="feature-card">
            <span class="feature-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">
                <path d="M4 19V5" />
                <path d="M4 19h16" />
                <path d="M8 17V9" />
                <path d="M12 17V7" />
                <path d="M16 17v-5" />
              </svg>
            </span>
            <div class="feature-copy">
              <strong>回测口径可复现</strong>
              <span>t+1 开盘成交、手续费与滑点、涨跌停与保证金建模，成本占毛利过高直接否决。</span>
            </div>
          </li>
          <li class="feature-card">
            <span class="feature-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">
                <path d="M12 3 5 6v6c0 4.4 3 7.6 7 9 4-1.4 7-4.6 7-9V6l-7-3Z" />
                <path d="m9 12 2 2 4-4" />
              </svg>
            </span>
            <div class="feature-copy">
              <strong>风控独立可兜底</strong>
              <span>Guardian 参数只读本地配置，超限或断线自动只平不开，不依赖界面与策略。</span>
            </div>
          </li>
        </ul>

        <footer class="brand-footer">
          <span>© 2026 mystabx</span>
          <span class="brand-footer-divider" aria-hidden="true"></span>
          <span>行情 · 策略 · 风控</span>
        </footer>
      </div>

      <div class="panel-decoration" aria-hidden="true">
        <div class="orb orb-1" />
        <div class="orb orb-2" />
        <div class="orb orb-3" />
        <div class="grid-lines" />
      </div>
    </section>

    <section class="form-panel">
      <div class="auth-toolbar">
        <div class="auth-toolbar-controls">
          <button
            class="auth-toolbar-btn"
            type="button"
            :title="theme.theme === 'dark' ? '切换浅色模式' : '切换深色模式'"
            @click="theme.toggle()"
          >
            <svg v-if="theme.theme !== 'dark'" class="icon-moon" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
              <path
                fill="currentColor"
                d="M240.448 240.448a384 384 0 1 0 559.424 525.696 448 448 0 0 1-542.016-542.08 391 391 0 0 0-17.408 16.384m181.056 362.048a384 384 0 0 0 525.632 16.384A448 448 0 1 1 405.056 76.8a384 384 0 0 0 16.448 525.696"
              />
            </svg>
            <svg v-else class="icon-sunny" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
              <path
                fill="currentColor"
                d="M512 704a192 192 0 1 0 0-384 192 192 0 0 0 0 384m0 64a256 256 0 1 1 0-512 256 256 0 0 1 0 512m0-704a32 32 0 0 1 32 32v64a32 32 0 0 1-64 0V96a32 32 0 0 1 32-32m0 768a32 32 0 0 1 32 32v64a32 32 0 1 1-64 0v-64a32 32 0 0 1 32-32M195.2 195.2a32 32 0 0 1 45.248 0l45.248 45.248a32 32 0 1 1-45.248 45.248L195.2 240.448a32 32 0 0 1 0-45.248m543.104 543.104a32 32 0 0 1 45.248 0l45.248 45.248a32 32 0 1 1-45.248 45.248l-45.248-45.248a32 32 0 0 1 0-45.248M96 480a32 32 0 0 1 32-32h64a32 32 0 0 1 0 64H128a32 32 0 0 1-32-32m768 0a32 32 0 0 1 32-32h64a32 32 0 1 1 0 64h-64a32 32 0 0 1-32-32M240.448 828.8a32 32 0 0 1 0-45.248l45.248-45.248a32 32 0 0 1 45.248 45.248L285.696 828.8a32 32 0 0 1-45.248 0m543.104-543.104a32 32 0 0 1 0-45.248l45.248-45.248a32 32 0 0 1 45.248 45.248l-45.248 45.248a32 32 0 0 1-45.248 0"
              />
            </svg>
          </button>
        </div>
      </div>

      <div class="form-wrapper">
        <div class="form-main">
          <div class="form-header">
            <p class="form-eyebrow">欢迎回来！</p>
            <div class="form-header-brand">
              <img :src="formWordmark" class="form-header-logo" alt="mystabx" />
              <p class="form-subtitle">登录您的账户，进入 mystabx 交易台</p>
            </div>
          </div>

          <div class="form-body">
            <form class="el-form el-form--large login-content-form" autocomplete="off" novalidate @submit.prevent="onSubmit">
              <div class="el-form-item el-form-item--large login-animation1">
                <div class="el-form-item__content">
                  <div class="el-input el-input--large login-input login-input--auth">
                    <div class="el-input__wrapper">
                      <span class="el-input__prefix">
                        <span class="login-field-icon" aria-hidden="true">
                          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M16 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z" />
                            <path stroke-linecap="round" stroke-linejoin="round" d="M12 14a7 7 0 0 0-7 7h14a7 7 0 0 0-7-7Z" />
                          </svg>
                        </span>
                      </span>
                      <input
                        v-model="username"
                        class="el-input__inner"
                        type="text"
                        placeholder="请输入用户名"
                        autocomplete="username"
                      />
                    </div>
                  </div>
                </div>
              </div>

              <div class="el-form-item el-form-item--large login-animation2">
                <div class="el-form-item__content">
                  <div class="el-input el-input--large login-input login-input--auth">
                    <div class="el-input__wrapper">
                      <span class="el-input__prefix">
                        <span class="login-field-icon" aria-hidden="true">
                          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M17 11V8a5 5 0 0 0-10 0v3" />
                            <rect x="5" y="11" width="14" height="10" rx="2" />
                            <circle cx="12" cy="16" r="1.25" fill="currentColor" stroke="none" />
                          </svg>
                        </span>
                      </span>
                      <input
                        v-model="password"
                        class="el-input__inner"
                        :type="showPassword ? 'text' : 'password'"
                        placeholder="请输入密码"
                        autocomplete="current-password"
                      />
                      <span class="el-input__suffix">
                        <span class="el-input__suffix-inner">
                          <button
                            type="button"
                            class="login-toggle-pwd"
                            :aria-label="showPassword ? '隐藏密码' : '显示密码'"
                            @click="showPassword = !showPassword"
                          >
                            <svg v-if="showPassword" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75">
                              <path stroke-linecap="round" stroke-linejoin="round" d="M3 3l18 18" />
                              <path
                                stroke-linecap="round"
                                stroke-linejoin="round"
                                d="M10.58 10.58A2 2 0 0 0 12 14c1.38 0 2.5-1.12 2.5-2.5 0-.42-.1-.82-.29-1.17"
                              />
                              <path
                                stroke-linecap="round"
                                stroke-linejoin="round"
                                d="M9.88 5.09A10.94 10.94 0 0 1 12 5c5.52 0 10 4.5 10 7s-1.02 2.28-2.62 3.72"
                              />
                              <path
                                stroke-linecap="round"
                                stroke-linejoin="round"
                                d="M6.61 6.61C4.39 8.09 3 10.2 2 12c1.5 2.5 5.5 7 10 7 1.05 0 2.06-.2 3-.57"
                              />
                            </svg>
                            <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75">
                              <path stroke-linecap="round" stroke-linejoin="round" d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7Z" />
                              <circle cx="12" cy="12" r="3" />
                            </svg>
                          </button>
                        </span>
                      </span>
                    </div>
                  </div>
                </div>
              </div>

              <p v-if="auth.error" class="login-error" role="alert">{{ auth.error }}</p>

              <div class="el-form-item el-form-item--large login-animation4 login-submit-item">
                <div class="el-form-item__content">
                  <button
                    type="submit"
                    class="el-button el-button--primary el-button--large login-btn login-btn--auth w-full"
                    :disabled="loading"
                  >
                    <span>{{ loading ? '验证中…' : '登 录' }}</span>
                  </button>
                </div>
              </div>
            </form>
          </div>
        </div>

        <div class="form-extra-wrap">
          <aside class="info-notice" role="note">
            <p class="info-title">
              <span class="info-title-icon" aria-hidden="true">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75">
                  <circle cx="12" cy="12" r="9" />
                  <path stroke-linecap="round" d="M12 10v6M12 7h.01" />
                </svg>
              </span>
              <span class="info-title-text">登录后您可以</span>
            </p>
            <ul class="info-list">
              <li>查看<strong>实时行情与 K 线</strong>，掌握合约盘口与成交变化</li>
              <li>管理<strong>策略与回测</strong>，运行 CTA 策略并查看回测报告</li>
              <li>核对<strong>持仓与资金</strong>，追踪委托、成交与当日盈亏</li>
              <li>配置<strong>风控规则</strong>，调整限额、频率与只平不开策略</li>
            </ul>
          </aside>
        </div>

        <div class="form-bottom">
          <p class="legal">
            Solo 默认账号 <code>owner</code> · 演示密码 <code>mystabx</code> · mock 鉴权后续对接
            <code>studio.auth</code>
          </p>
          <div class="login-footer">
            <p>mystabx</p>
          </div>
        </div>
      </div>
    </section>
  </div>
</template>
