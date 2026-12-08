<script setup>
import { computed, onMounted, onUnmounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { menuGroups, flatMenus } from '@/config/menus'
import { store, toggleTheme, logout, removeTab, resetTabs, toast } from '@/store'

const route = useRoute()
const router = useRouter()
const openKeys = reactive(new Set(['overview', 'call', 'model', 'attend']))
const userOpen = ref(false)
const search = ref('')
const searchInput = ref(null)

const activePath = computed(() => route.path)
const currentUser = computed(() => store.user || { name: '用户' })

function groupContains(group, path) {
  if (group.path === path) return true
  return (group.children || []).some((c) => groupContains(c, path))
}

function toggleGroup(key) {
  if (openKeys.has(key)) openKeys.delete(key)
  else openKeys.add(key)
}

function isGroupOpen(group) {
  return openKeys.has(group.key) || groupContains(group, activePath.value)
}

function isChildActive(item) {
  return item.path === activePath.value
}

function onMenuClick(item) {
  if (item.external) {
    window.open(item.href, '_blank', 'noopener')
    return
  }
  if (item.path) {
    router.push(item.path)
    store.mobileOpen = false
  }
}

function ensureParents(path) {
  const walk = (items, keys) => {
    for (const item of items) {
      if (item.path === path) keys.forEach((k) => openKeys.add(k))
      if (item.children) walk(item.children, item.key ? [...keys, item.key] : keys)
    }
  }
  menuGroups.forEach((g) => walk(g.children, [g.key]))
}

watch(
  () => route.path,
  (p) => ensureParents(p),
  { immediate: true },
)

const filteredMenus = computed(() => {
  const q = search.value.trim().toLowerCase()
  const list = flatMenus.filter((m) => m.path)
  if (!q) return list.slice(0, 12)
  return list.filter((m) => m.title.toLowerCase().includes(q) || m.path.toLowerCase().includes(q))
})

function openCommand() {
  store.commandOpen = true
  search.value = ''
  requestAnimationFrame(() => searchInput.value?.focus())
}

function gotoMenu(item) {
  store.commandOpen = false
  router.push(item.path)
}

function onKeydown(e) {
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
    e.preventDefault()
    openCommand()
  }
  if (e.key === 'Escape') {
    store.commandOpen = false
    store.noticesOpen = false
    userOpen.value = false
  }
}

function closeTab(tab) {
  const wasActive = route.path === tab.path
  const next = removeTab(tab.path)
  if (wasActive) router.push(next || store.tabs[store.tabs.length - 1]?.path || '/analytics')
}

function closeOthers() {
  store.tabs = store.tabs.filter((t) => t.path === route.path || !t.closable)
  resetTabsKeep()
  router.push(route.path)
}
function resetTabsKeep() {
  store.tabs = store.tabs.length ? store.tabs : [{ path: '/analytics', title: '分析页', icon: 'chart', closable: false }]
}

function refreshPage() {
  router.replace({ path: route.path, query: { ...route.query, _t: Date.now() } })
  toast('页面已刷新', 'success')
}

async function toggleFullscreen() {
  try {
    if (!document.fullscreenElement) await document.documentElement.requestFullscreen()
    else await document.exitFullscreen()
  } catch {
    toast('当前浏览器不支持全屏', 'error')
  }
}

function lockScreen() {
  logout()
  router.push('/login')
  toast('已安全退出', 'info')
}

function doLogout() {
  logout()
  router.push('/login')
  toast('已退出登录', 'info')
}

function markAllRead() {
  store.notifications = []
  store.noticesOpen = false
  toast('通知已全部标记为已读')
}

onMounted(() => {
  window.addEventListener('keydown', onKeydown)
  document.addEventListener('click', onDocClick)
})
onUnmounted(() => {
  window.removeEventListener('keydown', onKeydown)
  document.removeEventListener('click', onDocClick)
})

function onDocClick(e) {
  if (!e.target.closest('.user-trigger') && !e.target.closest('.user-dropdown')) userOpen.value = false
  if (!e.target.closest('.notice-trigger') && !e.target.closest('.notice-panel')) store.noticesOpen = false
}
</script>

<template>
  <div class="shell" :class="{ 'is-collapsed': store.collapsed }">
    <div v-if="store.mobileOpen" class="sidebar-mask" @click="store.mobileOpen = false"></div>

    <aside class="sidebar" :class="{ open: store.mobileOpen }">
      <div class="brand">
        <router-link to="/analytics" class="brand-link">
          <img src="/logo.svg" alt="SmartCall" class="brand-logo" />
          <span v-show="!store.collapsed" class="brand-name">SmartCall</span>
        </router-link>
        <button v-show="!store.collapsed" class="pin-btn" title="收起侧栏" @click="store.collapsed = true">
          <Icon name="panel-left-close" :size="15" />
        </button>
      </div>

      <div class="menu-scroll">
        <nav class="menu">
          <div v-for="group in menuGroups" :key="group.key" class="menu-group">
            <button
              class="group-trigger"
              :class="{ active: groupContains(group, activePath), open: isGroupOpen(group) }"
              :title="group.title"
              @click="toggleGroup(group.key)"
            >
              <Icon :name="group.icon" :size="17" class="group-icon" />
              <span v-show="!store.collapsed" class="group-title">{{ group.title }}</span>
              <Icon
                v-show="!store.collapsed"
                name="chevron-down"
                :size="14"
                class="chev"
                :class="{ rotated: !isGroupOpen(group) }"
              />
            </button>

            <div v-show="isGroupOpen(group) && !store.collapsed" class="submenu">
              <template v-for="item in group.children" :key="item.key || item.path || item.title">
                <div v-if="item.children" class="subgroup">
                  <div class="subgroup-title">
                    <Icon :name="item.icon" :size="14" />
                    <span>{{ item.title }}</span>
                  </div>
                  <button
                    v-for="child in item.children"
                    :key="child.path"
                    class="menu-item sub2"
                    :class="{ active: isChildActive(child) }"
                    @click="onMenuClick(child)"
                  >
                    <Icon :name="child.icon" :size="15" />
                    <span>{{ child.title }}</span>
                  </button>
                </div>
                <button
                  v-else
                  class="menu-item"
                  :class="{ active: isChildActive(item), external: item.external }"
                  @click="onMenuClick(item)"
                >
                  <Icon :name="item.icon" :size="15" />
                  <span>{{ item.title }}</span>
                  <Icon v-if="item.external" name="external-link" :size="12" class="ext" />
                </button>
              </template>
            </div>
          </div>
        </nav>
      </div>

      <div class="sidebar-foot">
        <div class="workspace-card" v-show="!store.collapsed">
          <div class="ws-card-top">
            <span class="dot dot-success"></span>
            <span>系统运行正常</span>
          </div>
          <div class="ws-card-sub">SmartCall v1.0.0 · 单体模式</div>
        </div>
        <button class="collapse-btn" @click="store.collapsed = !store.collapsed" :title="store.collapsed ? '展开侧栏' : '收起侧栏'">
          <Icon :name="store.collapsed ? 'chevrons-left' : 'chevron-left'" :size="16" :style="store.collapsed ? 'transform:rotate(180deg)' : ''" />
        </button>
      </div>
    </aside>

    <div class="main">
      <header class="header">
        <button class="icon-btn menu-toggle" @click="store.mobileOpen = true">
          <Icon name="menu" :size="19" />
        </button>
        <button class="icon-btn hide-sm" @click="store.collapsed = !store.collapsed" title="切换侧栏">
          <Icon name="panel-left" :size="18" />
        </button>

        <button class="header-search" @click="openCommand">
          <Icon name="search" :size="16" />
          <span>搜索菜单、页面与功能</span>
          <span class="kbd">Ctrl K</span>
        </button>

        <div class="header-right">
          <button class="conn-pill" @click="toast('媒体服务未连接：演示环境使用模拟数据', 'info')">
            <Icon name="wifi-off" :size="14" />
            <span>离线</span>
          </button>
          <button class="icon-btn hide-sm" title="切换主题" @click="toggleTheme">
            <Icon :name="store.theme === 'dark' ? 'sun' : 'moon'" :size="17" />
          </button>
          <button class="icon-btn hide-sm" title="语言" @click="toast('当前语言：简体中文', 'info')">
            <Icon name="globe" :size="17" />
          </button>
          <button class="icon-btn hide-sm" title="全屏" @click="toggleFullscreen">
            <Icon name="maximize" :size="17" />
          </button>
          <button class="icon-btn hide-sm" title="刷新" @click="refreshPage">
            <Icon name="refresh" :size="17" />
          </button>
          <button class="icon-btn hide-sm" title="锁定" @click="lockScreen">
            <Icon name="lock" :size="17" />
          </button>
          <button class="icon-btn notice-trigger" title="通知" @click.stop="store.noticesOpen = !store.noticesOpen">
            <Icon name="bell" :size="17" />
            <span v-if="store.notifications.length" class="notice-dot"></span>
          </button>

          <button class="user-trigger" @click.stop="userOpen = !userOpen">
            <img src="/avatar.svg" alt="" class="user-avatar" />
            <span class="user-name hide-sm">{{ currentUser.name }}</span>
            <Icon name="chevron-down" :size="13" class="hide-sm" />
          </button>
        </div>
      </header>

      <div class="tabs-bar">
        <div class="tabs-scroll">
          <router-link
            v-for="tab in store.tabs"
            :key="tab.path"
            :to="tab.path"
            class="tab"
            :class="{ active: route.path === tab.path }"
          >
            <Icon :name="tab.icon || 'file-text'" :size="14" />
            <span>{{ tab.title }}</span>
            <span v-if="tab.closable" class="tab-close" @click.prevent.stop="closeTab(tab)">
              <Icon name="x" :size="11" />
            </span>
          </router-link>
        </div>
        <div class="tab-actions">
          <button class="icon-btn" title="刷新当前页" @click="refreshPage"><Icon name="refresh" :size="15" /></button>
          <button class="icon-btn" title="关闭其他标签" @click="closeOthers"><Icon name="x" :size="15" /></button>
        </div>
      </div>

      <main class="content">
        <router-view v-slot="{ Component }">
          <transition name="page-fade" mode="out-in">
            <component :is="Component" :key="route.path" />
          </transition>
        </router-view>
      </main>
    </div>

    <div class="watermark" aria-hidden="true">
      <div class="watermark-inner">
        <span v-for="i in 60" :key="i">SmartCall</span>
      </div>
    </div>

    <transition name="fade">
      <div v-if="store.commandOpen" class="modal-mask" @click.self="store.commandOpen = false">
        <div class="command-modal">
          <div class="command-search">
            <Icon name="search" :size="18" />
            <input
              ref="searchInput"
              v-model="search"
              placeholder="搜索菜单，例如：通话、坐席、模型…"
              @keydown.enter="filteredMenus[0] && gotoMenu(filteredMenus[0])"
            />
            <span class="kbd">ESC</span>
          </div>
          <div class="command-list">
            <button v-for="m in filteredMenus" :key="m.path" class="command-item" @click="gotoMenu(m)">
              <span class="command-icon"><Icon :name="m.icon || 'file-text'" :size="16" /></span>
              <span class="command-title">{{ m.title }}</span>
              <span class="command-path">{{ m.path }}</span>
              <Icon name="arrow-right" :size="14" class="command-arrow" />
            </button>
            <div v-if="!filteredMenus.length" class="empty">没有找到匹配的菜单</div>
          </div>
          <div class="command-foot">
            <span><span class="kbd">↑</span><span class="kbd">↓</span> 浏览</span>
            <span><span class="kbd">↵</span> 打开</span>
            <span><span class="kbd">esc</span> 关闭</span>
          </div>
        </div>
      </div>
    </transition>

    <transition name="fade">
      <div v-if="store.noticesOpen" class="notice-panel">
        <div class="notice-head">
          <div>
            <div class="notice-title">通知中心</div>
            <div class="notice-sub">{{ store.notifications.length }} 条未读消息</div>
          </div>
          <button class="btn btn-sm btn-ghost" @click="markAllRead">全部已读</button>
        </div>
        <div class="notice-list">
          <div v-for="n in store.notifications" :key="n.id" class="notice-item">
            <span class="notice-ico" :class="n.type"><Icon :name="n.type === 'warning' ? 'alert-circle' : n.type === 'success' ? 'check-circle' : 'bell'" :size="15" /></span>
            <div>
              <div class="notice-item-title">{{ n.title }}</div>
              <div class="notice-item-desc">{{ n.desc }}</div>
              <div class="notice-item-time">{{ n.time }}</div>
            </div>
          </div>
          <div v-if="!store.notifications.length" class="empty">暂无新通知</div>
        </div>
      </div>
    </transition>

    <transition name="fade">
      <div v-if="userOpen" class="user-dropdown">
        <div class="user-card">
          <img src="/avatar.svg" alt="" class="user-avatar-lg" />
          <div>
            <div class="strong">{{ currentUser.name }}</div>
            <div class="text-xs muted">{{ currentUser.role }} · 租户 {{ currentUser.tenant }}</div>
          </div>
        </div>
        <div class="dropdown-divider"></div>
        <button class="dropdown-item" @click="toast('个人中心开发中', 'info'); userOpen = false"><Icon name="user" :size="15" />个人中心</button>
        <button class="dropdown-item" @click="store.settingsOpen = true; userOpen = false"><Icon name="settings" :size="15" />偏好设置</button>
        <button class="dropdown-item" @click="openCommand(); userOpen = false"><Icon name="search" :size="15" />全局搜索</button>
        <div class="dropdown-divider"></div>
        <button class="dropdown-item danger" @click="doLogout"><Icon name="log-out" :size="15" />退出登录</button>
      </div>
    </transition>
  </div>
</template>

<style scoped>
.shell {
  min-height: 100vh;
  background: var(--bg);
}
.sidebar {
  position: fixed;
  inset: 0 auto 0 0;
  width: var(--sidebar-w);
  background: var(--sidebar);
  border-right: 1px solid var(--border);
  display: flex;
  flex-direction: column;
  z-index: 200;
  transition: width 0.2s ease, transform 0.2s ease;
}
.is-collapsed .sidebar {
  width: 64px;
}
.brand {
  height: 52px;
  display: flex;
  align-items: center;
  padding: 0 12px 0 14px;
  flex-shrink: 0;
}
.brand-link {
  display: flex;
  align-items: center;
  gap: 9px;
  overflow: hidden;
  flex: 1;
}
.brand-logo {
  width: 30px;
  height: 30px;
  flex-shrink: 0;
}
.brand-name {
  font-size: 17px;
  font-weight: 700;
  letter-spacing: 0.2px;
  white-space: nowrap;
}
.pin-btn {
  border: 0;
  background: transparent;
  color: var(--subtle);
  width: 24px;
  height: 24px;
  display: grid;
  place-items: center;
  border-radius: 6px;
}
.pin-btn:hover {
  background: var(--bg);
  color: var(--text);
}
.menu-scroll {
  flex: 1;
  overflow-y: auto;
  padding: 6px 8px 10px;
}
.menu {
  display: flex;
  flex-direction: column;
  gap: 1px;
}
.group-trigger {
  width: 100%;
  height: 36px;
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 0 10px;
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: var(--text-2);
  font-size: 13.5px;
  text-align: left;
  transition: background 0.15s ease, color 0.15s ease;
}
.group-trigger:hover {
  background: var(--bg);
  color: var(--text);
}
.group-trigger.active {
  color: var(--text);
  font-weight: 500;
}
.group-icon {
  color: var(--muted);
}
.group-trigger.active .group-icon {
  color: var(--primary);
}
.group-title {
  flex: 1;
}
.chev {
  color: var(--subtle);
  transition: transform 0.18s ease;
}
.chev.rotated {
  transform: rotate(-90deg);
}
.submenu {
  padding: 2px 0 4px;
}
.menu-item {
  width: 100%;
  height: 34px;
  display: flex;
  align-items: center;
  gap: 9px;
  padding: 0 10px 0 36px;
  border: 0;
  border-radius: 7px;
  background: transparent;
  color: var(--text-2);
  font-size: 13px;
  text-align: left;
  transition: all 0.14s ease;
  position: relative;
}
.menu-item:hover {
  background: var(--bg);
  color: var(--text);
}
.menu-item.active {
  background: var(--primary-soft);
  color: var(--primary);
  font-weight: 500;
}
.menu-item.active::before {
  content: "";
  position: absolute;
  left: 16px;
  width: 4px;
  height: 4px;
  border-radius: 50%;
  background: var(--primary);
}
.menu-item.sub2 {
  padding-left: 52px;
  height: 32px;
  font-size: 12.5px;
}
.menu-item.sub2.active::before {
  left: 40px;
}
.menu-item .ext {
  margin-left: auto;
  color: var(--subtle);
}
.subgroup {
  padding-top: 2px;
}
.subgroup-title {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 7px 10px 5px 36px;
  font-size: 12px;
  color: var(--subtle);
}
.is-collapsed .menu-item {
  justify-content: center;
  padding: 0;
}
.is-collapsed .menu-item span {
  display: none;
}
.is-collapsed .subgroup-title {
  display: none;
}
.sidebar-foot {
  padding: 10px;
  border-top: 1px solid var(--border);
  display: flex;
  align-items: flex-end;
  gap: 6px;
}
.workspace-card {
  flex: 1;
  background: var(--card-2);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 8px 10px;
  min-width: 0;
}
.ws-card-top {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  font-weight: 500;
}
.ws-card-sub {
  font-size: 10.5px;
  color: var(--subtle);
  margin-top: 3px;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.collapse-btn {
  width: 28px;
  height: 28px;
  border-radius: 7px;
  border: 1px solid var(--border);
  background: var(--card);
  color: var(--muted);
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
.collapse-btn:hover {
  color: var(--primary);
  border-color: var(--primary);
}
.main {
  margin-left: var(--sidebar-w);
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  transition: margin-left 0.2s ease;
}
.is-collapsed .main {
  margin-left: 64px;
}
.header {
  height: var(--header-h);
  background: var(--header);
  border-bottom: 1px solid var(--border);
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 0 14px 0 8px;
  position: sticky;
  top: 0;
  z-index: 100;
}
.header-search {
  margin-left: 8px;
  width: min(420px, 34vw);
  height: 32px;
  display: flex;
  align-items: center;
  gap: 9px;
  padding: 0 9px;
  border: 1px solid transparent;
  border-radius: 8px;
  background: var(--bg);
  color: var(--muted);
  font-size: 12.5px;
  text-align: left;
  transition: all 0.16s ease;
}
.header-search:hover {
  border-color: var(--border-strong);
  background: var(--card);
  color: var(--text-2);
}
.header-search .kbd {
  margin-left: auto;
}
.header-right {
  margin-left: auto;
  display: flex;
  align-items: center;
  gap: 2px;
}
.conn-pill {
  display: flex;
  align-items: center;
  gap: 5px;
  height: 24px;
  padding: 0 9px;
  margin-right: 4px;
  border: 1px solid var(--border);
  border-radius: 99px;
  background: var(--card);
  color: var(--muted);
  font-size: 11.5px;
}
.conn-pill:hover {
  color: var(--text);
  border-color: var(--border-strong);
}
.notice-trigger {
  position: relative;
}
.notice-dot {
  position: absolute;
  top: 6px;
  right: 7px;
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--danger);
  border: 1px solid var(--card);
}
.user-trigger {
  display: flex;
  align-items: center;
  gap: 7px;
  border: 0;
  background: transparent;
  padding: 3px 6px 3px 3px;
  border-radius: 99px;
  margin-left: 4px;
}
.user-trigger:hover {
  background: var(--bg);
}
.user-avatar {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  object-fit: cover;
}
.user-name {
  font-size: 12.5px;
  color: var(--text-2);
  max-width: 90px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.tabs-bar {
  height: var(--tabs-h);
  background: var(--card);
  border-bottom: 1px solid var(--border);
  display: flex;
  align-items: center;
  padding: 0 8px;
  gap: 8px;
  position: sticky;
  top: var(--header-h);
  z-index: 90;
}
.tabs-scroll {
  display: flex;
  gap: 4px;
  overflow-x: auto;
  flex: 1;
  scrollbar-width: none;
}
.tabs-scroll::-webkit-scrollbar {
  display: none;
}
.tab {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 30px;
  padding: 0 9px;
  border-radius: 7px;
  font-size: 12.5px;
  color: var(--muted);
  white-space: nowrap;
  border: 1px solid transparent;
  transition: all 0.14s ease;
}
.tab:hover {
  background: var(--bg);
  color: var(--text);
}
.tab.active {
  background: var(--primary-soft);
  color: var(--primary);
  font-weight: 500;
}
.tab-close {
  width: 16px;
  height: 16px;
  border-radius: 4px;
  display: grid;
  place-items: center;
  color: inherit;
  opacity: 0.65;
}
.tab-close:hover {
  background: rgba(47, 107, 255, 0.16);
  opacity: 1;
}
.tab-actions {
  display: flex;
  gap: 2px;
  border-left: 1px solid var(--border);
  padding-left: 8px;
}
.tab-actions .icon-btn {
  width: 28px;
  height: 28px;
}
.content {
  flex: 1;
  min-width: 0;
}
.page-fade-enter-active,
.page-fade-leave-active {
  transition: opacity 0.12s ease;
}
.page-fade-enter-from,
.page-fade-leave-to {
  opacity: 0;
}
.watermark {
  position: fixed;
  inset: -15%;
  pointer-events: none;
  z-index: 50;
  overflow: hidden;
  opacity: 0.05;
}
.watermark-inner {
  display: grid;
  grid-template-columns: repeat(6, 1fr);
  gap: 60px 30px;
  transform: rotate(-24deg);
  width: 140%;
}
.watermark-inner span {
  font-size: 15px;
  font-weight: 600;
  color: var(--text);
  white-space: nowrap;
  text-align: center;
}
.command-modal {
  width: 620px;
  max-width: 100%;
  margin-top: 4vh;
  background: var(--card);
  border: 1px solid var(--border);
  border-radius: 12px;
  box-shadow: var(--shadow-md);
  overflow: hidden;
  animation: popIn 0.16s ease;
}
.command-search {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 14px 16px;
  border-bottom: 1px solid var(--border);
  color: var(--muted);
}
.command-search input {
  flex: 1;
  border: 0;
  outline: none;
  background: transparent;
  font-size: 14px;
  color: var(--text);
}
.command-list {
  max-height: 380px;
  overflow-y: auto;
  padding: 6px;
}
.command-item {
  width: 100%;
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 9px 10px;
  border: 0;
  border-radius: 8px;
  background: transparent;
  text-align: left;
  color: var(--text-2);
}
.command-item:hover {
  background: var(--primary-soft);
  color: var(--primary);
}
.command-icon {
  width: 28px;
  height: 28px;
  border-radius: 7px;
  background: var(--bg);
  display: grid;
  place-items: center;
  color: var(--muted);
}
.command-item:hover .command-icon {
  background: var(--card);
  color: var(--primary);
}
.command-title {
  font-size: 13px;
  color: var(--text);
}
.command-path {
  font-size: 11px;
  color: var(--subtle);
  font-family: monospace;
}
.command-arrow {
  margin-left: auto;
  color: var(--subtle);
}
.command-foot {
  display: flex;
  gap: 16px;
  padding: 9px 16px;
  border-top: 1px solid var(--border);
  color: var(--muted);
  font-size: 11px;
  background: var(--card-2);
}
.command-foot .kbd {
  margin-right: 3px;
}
.notice-panel {
  position: fixed;
  top: 46px;
  right: 76px;
  width: 340px;
  background: var(--card);
  border: 1px solid var(--border);
  border-radius: 10px;
  box-shadow: var(--shadow-md);
  z-index: 400;
  overflow: hidden;
}
.notice-head {
  display: flex;
  align-items: center;
  padding: 14px 16px;
  border-bottom: 1px solid var(--border);
}
.notice-title {
  font-size: 14px;
  font-weight: 600;
}
.notice-sub {
  font-size: 11.5px;
  color: var(--muted);
  margin-top: 2px;
}
.notice-head .btn {
  margin-left: auto;
}
.notice-list {
  max-height: 360px;
  overflow-y: auto;
}
.notice-item {
  display: flex;
  gap: 10px;
  padding: 12px 16px;
  border-bottom: 1px solid var(--border);
}
.notice-item:last-child {
  border-bottom: 0;
}
.notice-item:hover {
  background: var(--card-2);
}
.notice-ico {
  width: 28px;
  height: 28px;
  border-radius: 8px;
  display: grid;
  place-items: center;
  flex-shrink: 0;
  background: var(--info-soft);
  color: var(--info);
}
.notice-ico.warning {
  background: var(--warning-soft);
  color: var(--warning);
}
.notice-ico.success {
  background: var(--success-soft);
  color: var(--success);
}
.notice-item-title {
  font-size: 12.5px;
  font-weight: 500;
}
.notice-item-desc {
  font-size: 11.5px;
  color: var(--muted);
  margin-top: 2px;
  line-height: 1.5;
}
.notice-item-time {
  font-size: 10.5px;
  color: var(--subtle);
  margin-top: 4px;
}
.user-dropdown {
  position: fixed;
  top: 48px;
  right: 12px;
  width: 232px;
  background: var(--card);
  border: 1px solid var(--border);
  border-radius: 10px;
  box-shadow: var(--shadow-md);
  z-index: 400;
  padding: 6px;
}
.user-card {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 8px 8px 10px;
}
.user-avatar-lg {
  width: 38px;
  height: 38px;
  border-radius: 50%;
}
.dropdown-divider {
  height: 1px;
  background: var(--border);
  margin: 3px 4px;
}
.dropdown-item {
  width: 100%;
  display: flex;
  align-items: center;
  gap: 9px;
  border: 0;
  background: transparent;
  padding: 8px 9px;
  border-radius: 7px;
  color: var(--text-2);
  font-size: 12.5px;
  text-align: left;
}
.dropdown-item:hover {
  background: var(--bg);
  color: var(--text);
}
.dropdown-item.danger {
  color: var(--danger);
}
.dropdown-item.danger:hover {
  background: var(--danger-soft);
}
.sidebar-mask {
  display: none;
}
.fade-enter-active,
.fade-leave-active {
  transition: opacity 0.15s ease;
}
.fade-enter-from,
.fade-leave-to {
  opacity: 0;
}
@media (max-width: 900px) {
  .sidebar {
    transform: translateX(-100%);
  }
  .sidebar.open {
    transform: translateX(0);
  }
  .main,
  .is-collapsed .main {
    margin-left: 0;
  }
  .is-collapsed .sidebar {
    width: var(--sidebar-w);
  }
  .sidebar-mask {
    display: block;
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.4);
    z-index: 190;
  }
  .menu-toggle {
    display: inline-flex;
  }
  .header-search {
    width: auto;
    flex: 1;
    max-width: 260px;
  }
  .hide-sm {
    display: none !important;
  }
  .notice-panel {
    right: 8px;
    width: calc(100vw - 16px);
  }
}
@media (min-width: 901px) {
  .menu-toggle {
    display: none;
  }
}
</style>
