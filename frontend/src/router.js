import { createRouter, createWebHistory } from 'vue-router'
import { store, addTab } from '@/store'
import AppShell from '@/components/AppShell.vue'

const routes = [
  {
    path: '/login',
    name: 'login',
    component: () => import('@/views/Login.vue'),
    meta: { title: '登录', noTab: true },
  },
  {
    path: '/screen',
    name: 'screen',
    component: () => import('@/views/Screen.vue'),
    meta: { title: '数据大屏', noTab: true },
  },
  {
    path: '/',
    component: AppShell,
    redirect: '/analytics',
    children: [
      {
        path: 'workspace',
        redirect: '/analytics',
      },
      {
        path: 'analytics',
        component: () => import('@/views/Analytics.vue'),
        meta: { title: '分析页', icon: 'chart' },
      },
      {
        path: 'core/tenant',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '租户管理', icon: 'building', config: 'tenant' },
      },
      {
        path: 'core/org',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '部门管理', icon: 'network', config: 'org' },
      },
      {
        path: 'core/post',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '岗位管理', icon: 'user-check', config: 'post' },
      },
      {
        path: 'core/user',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '用户管理', icon: 'users', config: 'user' },
      },
      {
        path: 'core/dataScope',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '数据权限', icon: 'database', config: 'dataScope' },
      },
      {
        path: 'core/role',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '角色管理', icon: 'shield-check', config: 'role' },
      },
      {
        path: 'core/client',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '客户端管理', icon: 'monitor', config: 'client' },
      },
      {
        path: 'core/function',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '功能管理', icon: 'list', config: 'function' },
      },
      {
        path: 'core/param',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '参数管理', icon: 'sliders', config: 'param' },
      },
      {
        path: 'core/city',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '行政区划', icon: 'map-pin', config: 'city' },
      },
      {
        path: 'core/dict',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '字典管理', icon: 'book-open', config: 'dict' },
      },
      {
        path: 'resource/sms',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '短信配置', icon: 'message-square', config: 'sms' },
      },
      {
        path: 'resource/oss',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '对象存储', icon: 'archive', config: 'oss' },
      },
      {
        path: 'resource/file',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '文件管理', icon: 'folder', config: 'file' },
      },
      {
        path: 'log/error',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '错误日志', icon: 'alert-circle', config: 'errorLog' },
      },
      {
        path: 'log/operate',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '操作日志', icon: 'history', config: 'operateLog' },
      },
      {
        path: 'model/setting',
        component: () => import('@/views/call/Models.vue'),
        meta: { title: '模型设置', icon: 'sliders' },
      },
      {
        path: 'model/voice',
        component: () => import('@/views/call/Voices.vue'),
        meta: { title: '音色管理', icon: 'mic' },
      },
      {
        path: 'call/variable',
        component: () => import('@/views/call/Variables.vue'),
        meta: { title: '变量管理', icon: 'braces' },
      },
      {
        path: 'call/agent',
        component: () => import('@/views/call/Agents.vue'),
        meta: { title: '智能体', icon: 'bot' },
      },
      {
        path: 'call/ai-schedule',
        component: () => import('@/views/call/AiSchedule.vue'),
        meta: { title: 'AI 接听时段', icon: 'clock' },
      },
      {
        path: 'call/records',
        component: () => import('@/views/call/CallRecords.vue'),
        meta: { title: '通话记录', icon: 'history' },
      },
      {
        path: 'call/tickets',
        component: () => import('@/views/call/Tickets.vue'),
        meta: { title: '工单管理', icon: 'file-text' },
      },
      {
        path: 'call/line',
        component: () => import('@/views/call/Lines.vue'),
        meta: { title: '线路管理', icon: 'phone-call' },
      },
      {
        path: 'call/upstream',
        component: () => import('@/views/call/Upstream.vue'),
        meta: { title: '外线接入', icon: 'network' },
      },
      {
        path: 'call/task',
        component: () => import('@/views/call/Outbound.vue'),
        meta: { title: '外呼任务', icon: 'phone-outgoing' },
      },
      {
        path: 'call/ivr',
        component: () => import('@/views/call/Ivr.vue'),
        meta: { title: 'IVR 路由', icon: 'git-branch' },
      },
      {
        path: 'call/attend/seat',
        component: () => import('@/views/call/Seats.vue'),
        meta: { title: '坐席配置', icon: 'user-check' },
      },
      {
        path: 'call/attend/group',
        component: () => import('@/views/call/SeatGroups.vue'),
        meta: { title: '坐席组', icon: 'users' },
      },
      {
        path: 'call/attend/records',
        component: () => import('@/views/call/SeatCalls.vue'),
        meta: { title: '坐席通话', icon: 'phone-incoming' },
      },
      {
        path: 'call/attend/miss',
        component: () => import('@/views/call/SeatMiss.vue'),
        meta: { title: '坐席呼损', icon: 'phone-missed' },
      },
      {
        path: 'monitor/link',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '链路监控', icon: 'git-branch', config: 'monitorLink' },
      },
      {
        path: 'monitor/app',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '应用监控', icon: 'gauge', config: 'monitorApp' },
      },
      {
        path: 'monitor/elk',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: 'ELK监控', icon: 'search', config: 'monitorElk' },
      },
      {
        path: 'gateway/registry',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '注册中心', icon: 'server', config: 'registry' },
      },
      {
        path: 'gateway/limit',
        component: () => import('@/views/system/ResourcePage.vue'),
        meta: { title: '接口限流', icon: 'zap', config: 'limit' },
      },
    ],
  },
  { path: '/:pathMatch(.*)*', redirect: '/analytics' },
]

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes,
  scrollBehavior: () => ({ top: 0 }),
})

router.beforeEach((to) => {
  if (to.path === '/login') {
    return store.token ? '/analytics' : true
  }
  if (!store.token) {
    return { path: '/login', query: { redirect: to.fullPath } }
  }
  return true
})

router.afterEach((to) => {
  addTab(to)
  document.title = `${to.meta?.title || 'SmartCall'} - SmartCall`
})

export default router
