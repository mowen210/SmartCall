export const menuGroups = [
  {
    key: 'overview',
    title: '概览',
    icon: 'dashboard',
    children: [
      { title: '分析页', path: '/analytics', icon: 'chart' },
    ],
  },
  {
    key: 'tenant',
    title: '租户设置',
    icon: 'building',
    children: [{ title: '租户管理', path: '/core/tenant', icon: 'building' }],
  },
  {
    key: 'org',
    title: '组织管理',
    icon: 'users',
    children: [
      { title: '部门管理', path: '/core/org', icon: 'network' },
      { title: '岗位管理', path: '/core/post', icon: 'user-check' },
      { title: '用户管理', path: '/core/user', icon: 'users' },
    ],
  },
  {
    key: 'permission',
    title: '权限设置',
    icon: 'shield',
    children: [
      { title: '数据权限', path: '/core/dataScope', icon: 'database' },
      { title: '角色管理', path: '/core/role', icon: 'shield-check' },
    ],
  },
  {
    key: 'system',
    title: '系统管理',
    icon: 'settings',
    children: [
      { title: '客户端管理', path: '/core/client', icon: 'monitor' },
      { title: '功能管理', path: '/core/function', icon: 'list' },
      { title: '参数管理', path: '/core/param', icon: 'sliders' },
      { title: '行政区划', path: '/core/city', icon: 'map-pin' },
      { title: '字典管理', path: '/core/dict', icon: 'book-open' },
    ],
  },
  {
    key: 'resource',
    title: '资源管理',
    icon: 'database',
    children: [
      { title: '短信配置', path: '/resource/sms', icon: 'message-square' },
      { title: '对象存储', path: '/resource/oss', icon: 'archive' },
      { title: '文件管理', path: '/resource/file', icon: 'folder' },
    ],
  },
  {
    key: 'logs',
    title: '系统日志',
    icon: 'file-text',
    children: [
      { title: '错误日志', path: '/log/error', icon: 'alert-circle' },
      { title: '操作日志', path: '/log/operate', icon: 'history' },
    ],
  },
  {
    key: 'call',
    title: '呼叫中心',
    icon: 'phone',
    defaultOpen: true,
    children: [
      {
        title: '模型管理',
        icon: 'cpu',
        key: 'model',
        children: [
          { title: '模型设置', path: '/model/setting', icon: 'sliders' },
          { title: '音色管理', path: '/model/voice', icon: 'mic' },
        ],
      },
      { title: '变量管理', path: '/call/variable', icon: 'braces' },
      { title: '智能体', path: '/call/agent', icon: 'bot' },
      { title: 'AI 接听时段', path: '/call/ai-schedule', icon: 'clock' },
      { title: '通话记录', path: '/call/records', icon: 'history' },
      { title: '工单管理', path: '/call/tickets', icon: 'file-text' },
      { title: '线路管理', path: '/call/line', icon: 'phone-call' },
      { title: '外线接入', path: '/call/upstream', icon: 'network' },
      { title: '外呼任务', path: '/call/task', icon: 'phone-outgoing' },
      {
        title: '坐席管理',
        icon: 'headphones',
        key: 'attend',
        children: [
          { title: '坐席配置', path: '/call/attend/seat', icon: 'user-check' },
          { title: '坐席组', path: '/call/attend/group', icon: 'users' },
          { title: '坐席通话', path: '/call/attend/records', icon: 'phone-incoming' },
          { title: '坐席呼损', path: '/call/attend/miss', icon: 'phone-missed' },
        ],
      },
    ],
  },
  {
    key: 'monitor',
    title: '系统监控',
    icon: 'activity',
    children: [
      { title: '链路监控', path: '/monitor/link', icon: 'git-branch' },
      { title: '应用监控', path: '/monitor/app', icon: 'gauge' },
      { title: 'ELK监控', path: '/monitor/elk', icon: 'search' },
    ],
  },
  {
    key: 'gateway',
    title: '网关管理',
    icon: 'network',
    children: [
      { title: '注册中心', path: '/gateway/registry', icon: 'server' },
      { title: '接口限流', path: '/gateway/limit', icon: 'zap' },
    ],
  },
]

export const flatMenus = (() => {
  const list = []
  const walk = (items) => {
    items.forEach((item) => {
      if (item.path) list.push(item)
      if (item.children) walk(item.children)
    })
  }
  menuGroups.forEach((g) => walk(g.children))
  return list
})()

export function findMenuByPath(path) {
  return flatMenus.find((m) => m.path === path)
}
