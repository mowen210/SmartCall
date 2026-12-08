<script setup>
import { computed, onMounted, onUnmounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const data = ref({})
const loading = ref(false)
const busy = ref('')
const form = reactive({
  publicIp: '',
  enabled: false,
  account: '',
  password: '',
  sipHost: '',
  sipPort: 5060,
  expiry: 3600,
})

let timer = null

const running = computed(() => data.value.registrationLoop === '运行中')
const registered = computed(() => data.value.actualStatus === '已注册')
const statusTone = computed(() => {
  if (registered.value) return 'success'
  if (running.value) return 'warning'
  return 'neutral'
})
const statusText = computed(() => data.value.actualStatus || '未注册')

const stats = computed(() => [
  {
    label: '外线状态',
    value: data.value.enabled ? '已启用' : '未启用',
    note: '12328 转接入口',
    icon: 'network',
    tone: data.value.enabled ? 'green' : 'blue',
  },
  {
    label: '注册状态',
    value: statusText.value,
    note: registered.value ? 'PJSIP 注册正常' : running.value ? '等待上级响应' : '尚未发起注册',
    icon: 'wifi',
    tone: registered.value ? 'green' : running.value ? 'orange' : 'purple',
  },
  {
    label: '分机账号',
    value: data.value.account || '未配置',
    note: '上级 SIP 账号',
    icon: 'user-check',
    tone: 'blue',
    mono: true,
  },
  {
    label: '注册有效期',
    value: `${data.value.expiry || 3600}s`,
    note: `下次重注册 ${data.value.nextRegistration != null ? data.value.nextRegistration + 's' : '-'}`,
    icon: 'clock',
    tone: 'orange',
  },
])

function applyData(payload, syncForm = true) {
  data.value = payload || {}
  if (!syncForm) return
  const next = data.value
  Object.assign(form, {
    publicIp: next.publicIp || '',
    enabled: Boolean(next.enabled),
    account: next.account || '',
    password: '',
    sipHost: next.sipHost || '',
    sipPort: Number(next.sipPort || 5060),
    expiry: Number(next.expiry || 3600),
  })
}

async function load(silent = false, syncForm = true) {
  if (!silent) loading.value = true
  try {
    applyData(await api.upstreamStatus(), syncForm)
  } catch (error) {
    if (!silent) toast(error.message || '外线状态加载失败', 'error')
  } finally {
    if (!silent) loading.value = false
  }
}

onMounted(() => {
  load()
  timer = window.setInterval(() => load(true, false), 5000)
})

onUnmounted(() => {
  if (timer) window.clearInterval(timer)
})

async function saveConfig() {
  if (!form.account.trim() || !form.sipHost.trim()) {
    toast('请填写分机账号和上级 SIP 地址', 'error')
    return
  }
  busy.value = 'save'
  try {
    applyData(await api.upstreamSave({
      enabled: form.enabled,
      account: form.account.trim(),
      password: form.password,
      sipHost: form.sipHost.trim(),
      sipPort: Number(form.sipPort) || 5060,
      expiry: Number(form.expiry) || 3600,
    }))
    toast('外线配置已保存；点击“应用”后才会生效')
  } catch (error) {
    toast(error.message || '外线配置保存失败', 'error')
  } finally {
    busy.value = ''
  }
}

async function saveNetwork() {
  if (!form.publicIp.trim()) {
    toast('请填写公网 IP', 'error')
    return
  }
  busy.value = 'network'
  try {
    applyData(await api.upstreamNetwork({ publicIp: form.publicIp.trim() }))
    toast('公网 IP 已保存并应用')
  } catch (error) {
    toast(error.message || '公网 IP 应用失败', 'error')
  } finally {
    busy.value = ''
  }
}

async function toggleRegistration() {
  const start = !running.value
  if (!start && !window.confirm('停止注册后，上级将无法向本机发起呼叫，确认停止？')) return
  busy.value = 'apply'
  try {
    applyData(await api.upstreamApply(start ? 'start' : 'stop'))
    toast(start ? '注册已启动，请等待上级响应' : '注册已停止')
  } catch (error) {
    toast(error.message || (start ? '启动注册失败' : '停止注册失败'), 'error')
  } finally {
    busy.value = ''
  }
}

function refresh() {
  load(true, false)
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="network" :size="20" /></div>
      <div>
        <h1>外线接入</h1>
        <p>配置公网出口并向上级 SIP 注册，用于 12328 等号码转入；保存后需应用才会发起注册。</p>
      </div>
      <div class="page-actions">
        <button class="btn" :disabled="loading" @click="refresh">
          <Icon name="refresh" :size="15" />刷新状态
        </button>
      </div>
    </div>

    <div class="stat-row">
      <div v-for="s in stats" :key="s.label" class="card stat-card">
        <span class="stat-ico" :class="s.tone"><Icon :name="s.icon" :size="18" /></span>
        <div class="stat-copy">
          <div class="stat-value" :class="{ mono: s.mono }">{{ s.value }}</div>
          <div class="stat-label">{{ s.label }}</div>
          <div class="stat-note">{{ s.note }}</div>
        </div>
      </div>
    </div>

    <div class="upstream-grid">
      <section class="card">
        <div class="section-head">
          <div class="section-icon blue"><Icon name="globe" :size="18" /></div>
          <div>
            <h2>网络配置（公网 IP）</h2>
            <p>NAT 环境下填写路由器或云主机的公网 IP，用于 SIP Contact/Via 与 SDP c= 行。</p>
          </div>
          <span class="badge" :class="form.publicIp ? 'badge-success' : 'badge-neutral'">
            <span class="dot"></span>{{ form.publicIp ? '已配置' : '未配置' }}
          </span>
        </div>
        <div class="card-body">
          <div class="field network-field">
            <label>公网 IP</label>
            <div class="inline-input">
              <input v-model="form.publicIp" class="input" placeholder="如 222.87.49.92" />
              <button class="btn btn-primary" :disabled="busy === 'network'" @click="saveNetwork">
                <Icon name="save" :size="15" />保存并应用
              </button>
            </div>
          </div>
          <div class="tip-line">
            <Icon name="alert-circle" :size="14" />
            <span>修改后立即写入 PJSIP transport 并 reload，无需重启 Asterisk。内网测试环境请保持当前地址不变。</span>
          </div>
        </div>
      </section>

      <section class="card">
        <div class="section-head">
          <div class="section-icon purple"><Icon name="server" :size="18" /></div>
          <div>
            <h2>外线（向上级 SIP 注册为客户端）</h2>
            <p>用于 12328 等上级平台把电话转接进我司；本机作为 SIP 客户端主动注册到上级。</p>
          </div>
          <span class="badge" :class="form.enabled ? 'badge-primary' : 'badge-neutral'">
            <span class="dot"></span>{{ form.enabled ? '已启用' : '未启用' }}
          </span>
        </div>
        <div class="card-body">
          <div class="enable-row" :class="{ active: form.enabled }">
            <div class="enable-copy">
              <div class="enable-title">启用外线</div>
              <p>启用后点击“应用（启动注册）”，系统会向上级 SIP 发起 REGISTER。</p>
            </div>
            <button
              type="button"
              class="switch"
              :class="{ on: form.enabled }"
              :aria-pressed="form.enabled"
              aria-label="启用外线"
              @click="form.enabled = !form.enabled"
            ></button>
          </div>

          <div class="form-grid upstream-form">
            <div class="field span-2">
              <label>分机账号 / 用户</label>
              <input v-model="form.account" class="input" placeholder="如 88888065" autocomplete="off" />
            </div>
            <div class="field span-2">
              <label>密码</label>
              <input
                v-model="form.password"
                class="input"
                type="password"
                :placeholder="data.passwordSet ? '已设置，留空表示不修改' : '请输入 SIP 密码'"
                autocomplete="new-password"
              />
              <span v-if="data.passwordSet" class="field-note">密码已保存，接口不会回显</span>
            </div>
            <div class="field span-2">
              <label>注册有效期（秒）</label>
              <input v-model.number="form.expiry" class="input" type="number" min="30" />
            </div>
            <div class="field span-3">
              <label>上级 SIP 地址</label>
              <input v-model="form.sipHost" class="input" placeholder="如 122.112.227.1" />
            </div>
            <div class="field span-3">
              <label>上级 SIP 端口</label>
              <input v-model.number="form.sipPort" class="input" type="number" min="1" max="65535" />
            </div>
          </div>

          <div class="action-row">
            <span class="action-note">修改配置后请先保存，再应用。</span>
            <div class="action-buttons">
              <button class="btn" :disabled="busy === 'save'" @click="saveConfig">
                <Icon name="save" :size="15" />保存配置
              </button>
              <button
                class="btn"
                :class="running ? 'btn-danger' : 'btn-primary'"
                :disabled="busy === 'apply'"
                @click="toggleRegistration"
              >
                <Icon :name="running ? 'pause' : 'play'" :size="15" />
                {{ running ? '停止注册' : '应用（启动注册）' }}
              </button>
            </div>
          </div>

          <div class="tip-line">
            <Icon name="alert-circle" :size="14" />
            <span>
              上级 SIP 必须允许本机 IP 注册，并放行 UDP 5060 与 RTP 端口；注册成功后，来电会进入
              <code>inbound-dialer</code> 交给智能体接待。
            </span>
          </div>
        </div>
      </section>

      <section class="card status-card">
        <div class="section-head">
          <div class="section-icon green"><Icon name="activity" :size="18" /></div>
          <div>
            <h2>当前外线状态</h2>
            <p>状态每 5 秒自动刷新，以下结果来自 Asterisk PJSIP 实时数据。</p>
          </div>
          <span class="badge" :class="'badge-' + statusTone">
            <span class="dot"></span>{{ statusText }}
          </span>
        </div>
        <div class="card-body">
          <div class="status-grid">
            <div class="status-item">
              <span>启用</span>
              <strong>{{ data.enabled ? '是' : '否' }}</strong>
            </div>
            <div class="status-item">
              <span>账号</span>
              <strong class="mono">{{ data.account || '-' }}</strong>
            </div>
            <div class="status-item">
              <span>上级服务器</span>
              <strong class="mono">{{ data.server || '-' }}</strong>
            </div>
            <div class="status-item">
              <span>有效期（秒）</span>
              <strong>{{ data.expiry || 3600 }}</strong>
            </div>
            <div class="status-item">
              <span>注册循环</span>
              <strong :class="running ? 'text-success' : 'text-muted'">{{ data.registrationLoop || '已停止' }}</strong>
            </div>
            <div class="status-item">
              <span>实际注册状态</span>
              <strong :class="registered ? 'text-success' : running ? 'text-warning' : 'text-muted'">{{ statusText }}</strong>
            </div>
            <div class="status-item">
              <span>下次重注册（秒）</span>
              <strong>{{ data.nextRegistration ?? '-' }}</strong>
            </div>
            <div class="status-item">
              <span>注册到期时间</span>
              <strong class="mono">{{ data.expiresAt || '-' }}</strong>
            </div>
          </div>

          <div v-if="data.contactUri" class="detail-line">
            <span>Contact</span>
            <code>{{ data.contactUri }}</code>
          </div>
          <div v-if="data.registrationDetail" class="detail-line">
            <span>注册详情</span>
            <code>{{ data.registrationDetail }}</code>
          </div>
          <div class="status-message" :class="registered ? 'is-success' : running ? 'is-warning' : 'is-muted'">
            <Icon :name="registered ? 'check-circle' : running ? 'loader' : 'alert-circle'" :size="15" />
            <span>{{ data.message || '尚未启动注册' }}</span>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon {
  width: 40px;
  height: 40px;
  border-radius: 10px;
  background: var(--primary-soft);
  color: var(--primary);
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
.stat-row {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 14px;
}
.stat-card {
  display: flex;
  gap: 12px;
  padding: 15px 18px;
  min-width: 0;
}
.stat-ico {
  width: 36px;
  height: 36px;
  border-radius: 9px;
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
.stat-ico.blue { background: var(--primary-soft); color: var(--primary); }
.stat-ico.green { background: var(--success-soft); color: var(--success); }
.stat-ico.purple { background: var(--purple-soft); color: var(--purple); }
.stat-ico.orange { background: var(--warning-soft); color: var(--warning); }
.stat-copy {
  min-width: 0;
}
.stat-value {
  font-size: 21px;
  font-weight: 650;
  line-height: 1.2;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.stat-value.mono {
  font-family: "SFMono-Regular", Consolas, "Liberation Mono", Menlo, monospace;
  font-size: 18px;
  letter-spacing: -0.2px;
}
.stat-label {
  font-size: 12px;
  color: var(--text-2);
  margin-top: 1px;
}
.stat-note {
  font-size: 10.5px;
  color: var(--subtle);
  margin-top: 2px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.upstream-grid {
  display: grid;
  gap: 14px;
}
.section-head {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  padding: 16px 20px 14px;
  border-bottom: 1px solid var(--border);
}
.section-head h2 {
  font-size: 15px;
  font-weight: 650;
  line-height: 1.35;
}
.section-head p {
  margin-top: 3px;
  color: var(--muted);
  font-size: 12px;
}
.section-head > .badge {
  margin-left: auto;
  margin-top: 3px;
  flex-shrink: 0;
}
.section-icon {
  width: 34px;
  height: 34px;
  border-radius: 9px;
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
.section-icon.blue { background: var(--primary-soft); color: var(--primary); }
.section-icon.purple { background: var(--purple-soft); color: var(--purple); }
.section-icon.green { background: var(--success-soft); color: var(--success); }
.card-body {
  padding: 18px 20px 20px;
}
.network-field {
  max-width: 760px;
}
.inline-input {
  display: flex;
  gap: 10px;
}
.inline-input .input {
  flex: 1;
  min-width: 0;
}
.upstream-form {
  grid-template-columns: repeat(6, minmax(0, 1fr));
  gap: 14px 16px;
}
.upstream-form .span-2 {
  grid-column: span 2;
}
.upstream-form .span-3 {
  grid-column: span 3;
}
.enable-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 18px;
  padding: 12px 14px;
  margin-bottom: 16px;
  border: 1px solid var(--border);
  border-radius: 8px;
  background: var(--card-2);
  transition: border-color 0.15s ease, background 0.15s ease;
}
.enable-row.active {
  border-color: var(--primary-soft);
  background: var(--primary-soft-2);
}
.enable-title {
  font-size: 13px;
  font-weight: 600;
  color: var(--text);
}
.enable-row p {
  margin-top: 2px;
  color: var(--muted);
  font-size: 12px;
}
.enable-row .switch {
  flex-shrink: 0;
  cursor: pointer;
}
.field-note {
  display: block;
  margin-top: 5px;
  color: var(--subtle);
  font-size: 11px;
}
.action-row {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-top: 18px;
  padding-top: 16px;
  border-top: 1px dashed var(--border);
}
.action-note {
  color: var(--muted);
  font-size: 12px;
}
.action-buttons {
  display: flex;
  gap: 10px;
  margin-left: auto;
}
.tip-line {
  display: flex;
  align-items: flex-start;
  gap: 7px;
  margin-top: 12px;
  color: var(--muted);
  font-size: 12px;
  line-height: 1.65;
}
.tip-line svg {
  flex-shrink: 0;
  margin-top: 2px;
}
.tip-line code {
  padding: 1px 5px;
  border-radius: 4px;
  background: var(--bg-deep);
  color: var(--text-2);
}
.status-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  overflow: hidden;
}
.status-item {
  padding: 12px 14px;
  border-right: 1px solid var(--border);
  border-bottom: 1px solid var(--border);
  min-width: 0;
}
.status-item:nth-child(4n) { border-right: 0; }
.status-item:nth-last-child(-n + 4) { border-bottom: 0; }
.status-item span {
  display: block;
  color: var(--muted);
  font-size: 11px;
  margin-bottom: 4px;
}
.status-item strong {
  display: block;
  font-size: 13px;
  font-weight: 600;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.text-success { color: var(--success); }
.text-warning { color: var(--warning); }
.text-muted { color: var(--muted); }
.detail-line {
  display: flex;
  gap: 10px;
  align-items: baseline;
  margin-top: 10px;
  font-size: 12px;
}
.detail-line span {
  flex: 0 0 74px;
  color: var(--muted);
}
.detail-line code {
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  color: var(--text-2);
}
.status-message {
  display: flex;
  align-items: center;
  gap: 7px;
  margin-top: 14px;
  padding: 10px 12px;
  border: 1px solid var(--border);
  border-radius: 8px;
  background: var(--card-2);
  color: var(--text-2);
  font-size: 12px;
}
.status-message.is-success {
  border-color: transparent;
  background: var(--success-soft);
  color: var(--success);
}
.status-message.is-warning {
  border-color: transparent;
  background: var(--warning-soft);
  color: var(--warning);
}
.status-message svg {
  flex-shrink: 0;
}
@media (max-width: 1200px) {
  .upstream-form { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .upstream-form .span-2,
  .upstream-form .span-3 { grid-column: auto; }
}
@media (max-width: 1000px) {
  .stat-row { grid-template-columns: 1fr 1fr; }
  .status-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .status-item:nth-child(4n) { border-right: 1px solid var(--border); }
  .status-item:nth-child(2n) { border-right: 0; }
  .status-item:nth-last-child(-n + 4) { border-bottom: 1px solid var(--border); }
  .status-item:nth-last-child(-n + 2) { border-bottom: 0; }
}
@media (max-width: 700px) {
  .stat-row { grid-template-columns: 1fr; }
  .upstream-form { grid-template-columns: 1fr; }
  .inline-input { flex-direction: column; }
  .action-row { flex-direction: column; align-items: stretch; }
  .action-note { margin-bottom: -2px; }
  .action-buttons { flex-direction: column; margin-left: 0; }
  .action-buttons .btn { justify-content: center; }
  .status-grid { grid-template-columns: 1fr; }
  .status-item { border-right: 0 !important; border-bottom: 1px solid var(--border) !important; }
  .status-item:last-child { border-bottom: 0 !important; }
}
</style>
