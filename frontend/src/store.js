import { reactive, computed } from 'vue'
import { api } from '@/api'

const TOKEN_KEY = 'smartcall-token'
const USER_KEY = 'smartcall-user'
const THEME_KEY = 'smartcall-theme'
const TABS_KEY = 'smartcall-tabs'

function readJson(key, fallback) {
  try {
    const raw = localStorage.getItem(key)
    return raw ? JSON.parse(raw) : fallback
  } catch {
    return fallback
  }
}

const DEFAULT_TAB = { path: '/analytics', title: '分析页', icon: 'chart', closable: false }
const storedTabs = readJson(TABS_KEY, null)
const initialTabs = (Array.isArray(storedTabs) ? storedTabs : [])
  .filter((tab) => tab?.path && tab.path !== '/workspace')
if (!initialTabs.length) initialTabs.push({ ...DEFAULT_TAB })

const storedToken = localStorage.getItem(TOKEN_KEY) || ''
const initialToken = storedToken.startsWith('demo.') ? '' : storedToken
if (!initialToken) {
  localStorage.removeItem(TOKEN_KEY)
  localStorage.removeItem(USER_KEY)
}

export const store = reactive({
  token: initialToken,
  user: initialToken ? readJson(USER_KEY, null) : null,
  theme: localStorage.getItem(THEME_KEY) || 'light',
  collapsed: false,
  mobileOpen: false,
  settingsOpen: false,
  commandOpen: false,
  noticesOpen: false,
  tabs: initialTabs,
  toasts: [],
  notifications: [
    { id: 1, title: '外呼任务已完成', desc: '“春季回访”任务 1,280 个号码全部拨打完成', time: '5 分钟前', type: 'success' },
    { id: 2, title: 'SIP 线路告警', desc: '中继线路 SIP-02 注册失败，已自动切换备用线路', time: '26 分钟前', type: 'warning' },
    { id: 3, title: '模型调用额度提醒', desc: '通义千问本月额度已使用 82%', time: '1 小时前', type: 'info' },
  ],
})

export const isLoggedIn = computed(() => Boolean(store.token))

export function applyTheme(theme) {
  store.theme = theme
  document.documentElement.dataset.theme = theme
  localStorage.setItem(THEME_KEY, theme)
}

export function toggleTheme() {
  applyTheme(store.theme === 'dark' ? 'light' : 'dark')
}

export async function login({ username = '', password = '', tenant = '000000', remember = false } = {}) {
  const auth = await api.login({
    tenantCode: tenant,
    loginId: username,
    passWord: password,
    grantType: 'password',
  })
  if (!auth?.accessToken) throw new Error('登录失败：后端未返回 token')

  store.token = auth.accessToken
  localStorage.setItem(TOKEN_KEY, store.token)
  if (remember) localStorage.setItem('smartcall-remember', tenant)

  let info = null
  try {
    info = await api.loginInfo()
  } catch {
    // token 已拿到；用户信息接口失败时仍允许进入系统
  }
  const user = {
    name: info?.nickName || info?.username || username,
    username: info?.username || username,
    tenant,
    role: info?.roles?.length ? '管理员' : '用户',
    avatar: info?.avatar || '',
  }
  store.user = user
  localStorage.setItem(USER_KEY, JSON.stringify(user))
  store.tabs = [{ ...DEFAULT_TAB }]
  persistTabs()
}

export function logout() {
  store.token = ''
  store.user = null
  localStorage.removeItem(TOKEN_KEY)
  localStorage.removeItem(USER_KEY)
  store.tabs = [{ ...DEFAULT_TAB }]
  persistTabs()
}

export function persistTabs() {
  try {
    localStorage.setItem(TABS_KEY, JSON.stringify(store.tabs))
  } catch {
    /* ignore quota errors */
  }
}

export function addTab(route) {
  if (!route.meta?.title || route.meta?.noTab) return
  const existing = store.tabs.find((t) => t.path === route.path)
  if (existing) return
  store.tabs.push({
    path: route.path,
    title: route.meta.title,
    icon: route.meta.icon || 'file-text',
    closable: route.path !== '/analytics',
  })
  if (store.tabs.length > 12) {
    const idx = store.tabs.findIndex((t) => t.closable)
    if (idx >= 0) store.tabs.splice(idx, 1)
  }
  persistTabs()
}

export function removeTab(path) {
  const idx = store.tabs.findIndex((t) => t.path === path)
  if (idx < 0) return '/analytics'
  const wasActive = store.tabs.length && idx === store.tabs.length - 1
  store.tabs.splice(idx, 1)
  persistTabs()
  return wasActive ? store.tabs[Math.max(0, idx - 1)]?.path || '/analytics' : null
}

export function resetTabs() {
  store.tabs = [{ ...DEFAULT_TAB }]
  persistTabs()
}

let toastId = 0
export function toast(message, type = 'success', duration = 2600) {
  const id = ++toastId
  store.toasts.push({ id, message, type })
  window.setTimeout(() => {
    const i = store.toasts.findIndex((t) => t.id === id)
    if (i >= 0) store.toasts.splice(i, 1)
  }, duration)
}

export function formatNumber(n) {
  return Number(n).toLocaleString('zh-CN')
}
