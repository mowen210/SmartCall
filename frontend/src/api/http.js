const API_BASE = (import.meta.env.VITE_API_BASE_URL || '/api').replace(/\/$/, '')
const CLIENT_CODE = import.meta.env.VITE_CLIENT_CODE || 'admin'
const CLIENT_SECRET = import.meta.env.VITE_CLIENT_SECRET || 'SCewmm'
const CLIENT_BASIC = btoa(`${CLIENT_CODE}:${CLIENT_SECRET}`)

export async function request(path, { method = 'GET', body, auth = true, headers = {} } = {}) {
  const nextHeaders = { Accept: 'application/json', ...headers }
  if (body !== undefined && !(body instanceof FormData)) {
    nextHeaders['Content-Type'] = 'application/json'
  }
  if (auth) {
    const token = localStorage.getItem('smartcall-token')
    if (token) nextHeaders.Authorization = `jpower ${token}`
  }

  const response = await fetch(`${API_BASE}${path}`, {
    method,
    headers: nextHeaders,
    body: body === undefined ? undefined : body instanceof FormData ? body : JSON.stringify(body),
  })

  const text = await response.text()
  let payload = null
  try {
    payload = text ? JSON.parse(text) : null
  } catch {
    payload = text
  }

  if (!response.ok) {
    if (response.status === 401) {
      localStorage.removeItem('smartcall-token')
      localStorage.removeItem('smartcall-user')
      const loginPath = `${import.meta.env.BASE_URL || '/'}login`
      if (!window.location.pathname.endsWith('/login')) window.location.assign(loginPath)
    }
    throw new Error(payload?.message || `请求失败（HTTP ${response.status}）`)
  }
  if (payload && (payload.status === false || payload.success === false)) {
    throw new Error(payload.message || '请求失败')
  }
  return payload?.data ?? payload
}

export async function requestBlob(path, { auth = true, headers = {} } = {}) {
  const nextHeaders = { ...headers }
  if (auth) {
    const token = localStorage.getItem('smartcall-token')
    if (token) nextHeaders.Authorization = `jpower ${token}`
  }
  const response = await fetch(`${API_BASE}${path}`, { headers: nextHeaders })
  if (!response.ok) {
    if (response.status === 401) {
      localStorage.removeItem('smartcall-token')
      localStorage.removeItem('smartcall-user')
      const loginPath = `${import.meta.env.BASE_URL || '/'}login`
      if (!window.location.pathname.endsWith('/login')) window.location.assign(loginPath)
    }
    const text = await response.text()
    let payload = null
    try { payload = text ? JSON.parse(text) : null } catch { payload = text }
    throw new Error(payload?.message || `请求失败（HTTP ${response.status}）`)
  }
  return response.blob()
}

export { API_BASE, CLIENT_BASIC }
