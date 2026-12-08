import { request, requestBlob, CLIENT_BASIC } from './http'

function query(params) {
  const search = new URLSearchParams()
  Object.entries(params).forEach(([key, value]) => {
    if (value !== undefined && value !== null && value !== '') search.set(key, value)
  })
  return search.toString()
}

export const api = {
  login: (payload) =>
    request('/smart-auth/auth/login', {
      method: 'POST',
      auth: false,
      headers: { 'jpower-auth': `Basic ${CLIENT_BASIC}` },
      body: payload,
    }),
  loginInfo: () => request('/smart-user/core/user/loginInfo'),
  users: (params = {}) => request(`/smart-user/core/user/list?${query(params)}`),
  overview: (period = 'today') => request(`/smart-aster/call/overview?period=${encodeURIComponent(period)}`),
  records: (params) => request(`/smart-aster/call/records?${query(params)}`),
  recordDetail: (id) => request(`/smart-aster/call/records/${encodeURIComponent(id)}`),
  recordingBlob: (id) => requestBlob(`/smart-resource/file/download/${encodeURIComponent(id)}`),

  tickets: (params = {}) => request(`/smart-aster/call/tickets?${query(params)}`),
  ticketDetail: (id) => request(`/smart-aster/call/tickets/${encodeURIComponent(id)}`),
  ticketCreate: (payload) => request('/smart-aster/call/tickets', { method: 'POST', body: payload }),
  ticketUpdate: (id, payload) =>
    request(`/smart-aster/call/tickets/${encodeURIComponent(id)}`, { method: 'PUT', body: payload }),

  resourceList: (module, params = {}) =>
    request(`/smart-system/ui/resource/${encodeURIComponent(module)}?${query(params)}`),
  resourceCreate: (module, payload) =>
    request(`/smart-system/ui/resource/${encodeURIComponent(module)}`, { method: 'POST', body: payload }),
  resourceUpdate: (module, id, payload) =>
    request(`/smart-system/ui/resource/${encodeURIComponent(module)}/${encodeURIComponent(id)}`, {
      method: 'PUT',
      body: payload,
    }),
  resourceDelete: (module, id) =>
    request(`/smart-system/ui/resource/${encodeURIComponent(module)}/${encodeURIComponent(id)}`, { method: 'DELETE' }),

  callList: (module, params = {}) =>
    request(`/smart-aster/ui/call/${encodeURIComponent(module)}?${query(params)}`),
  maxkbKnowledgeBases: () => request('/smart-aster/ui/call/maxkb/knowledge-bases'),
  callCreate: (module, payload) =>
    request(`/smart-aster/ui/call/${encodeURIComponent(module)}`, { method: 'POST', body: payload }),
  callUpdate: (module, id, payload) =>
    request(`/smart-aster/ui/call/${encodeURIComponent(module)}/${encodeURIComponent(id)}`, {
      method: 'PUT',
      body: payload,
    }),
  callDelete: (module, id) =>
    request(`/smart-aster/ui/call/${encodeURIComponent(module)}/${encodeURIComponent(id)}`, { method: 'DELETE' }),
  aiScheduleOverview: () => request('/smart-aster/ui/call/ai-schedule/overview'),
  aiScheduleSaveConfig: (payload) =>
    request('/smart-aster/ui/call/ai-schedule/config', { method: 'PUT', body: payload }),
  aiScheduleCreateRange: (payload) =>
    request('/smart-aster/ui/call/ai-schedule/ranges', { method: 'POST', body: payload }),
  aiScheduleUpdateRange: (id, payload) =>
    request(`/smart-aster/ui/call/ai-schedule/ranges/${encodeURIComponent(id)}`, {
      method: 'PUT',
      body: payload,
    }),
  aiScheduleDeleteRange: (id) =>
    request(`/smart-aster/ui/call/ai-schedule/ranges/${encodeURIComponent(id)}`, { method: 'DELETE' }),
  seatCheckin: (id) =>
    request(`/smart-aster/ui/call/seats/${encodeURIComponent(id)}/checkin`, { method: 'POST' }),
  seatCheckout: (id) =>
    request(`/smart-aster/ui/call/seats/${encodeURIComponent(id)}/checkout`, { method: 'POST' }),

  upstreamStatus: () => request('/smart-aster/call/upstream'),
  upstreamSave: (payload) =>
    request('/smart-aster/call/upstream/config', { method: 'POST', body: payload }),
  upstreamNetwork: (payload) =>
    request('/smart-aster/call/upstream/network', { method: 'POST', body: payload }),
  upstreamApply: (action) =>
    request(`/smart-aster/call/upstream/apply?action=${encodeURIComponent(action)}`, { method: 'POST' }),

  uploadFile: (file) => {
    const body = new FormData()
    body.append('file', file)
    return request('/smart-resource/file/upload', { method: 'POST', body })
  },
  fileUrl: (id) => request(`/smart-resource/file/url/${encodeURIComponent(id)}`),
}
