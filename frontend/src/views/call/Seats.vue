<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)
const busyId = ref(null)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('seats')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '坐席加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const keyword = ref('')
const statusFilter = ref('')
const modalOpen = ref(false)
const editing = ref(null)
const form = reactive({ name: '', username: '', extension: '', group: '售后一组', role: '坐席', phone: '', sipPassword: '123456' })

const filtered = computed(() =>
  rows.value.filter((s) => {
    if (statusFilter.value && s.status !== statusFilter.value) return false
    if (keyword.value && !`${s.name}${s.username}${s.extension}${s.group}`.includes(keyword.value)) return false
    return true
  }),
)

const stats = computed(() => [
  { label: '坐席总数', value: rows.value.length, note: '当前租户坐席', icon: 'users', tone: 'blue' },
  { label: '在线坐席', value: rows.value.filter((s) => ['空闲', '通话中', '小休'].includes(s.status)).length, note: '已签入队列', icon: 'signal', tone: 'green' },
  { label: '通话中', value: rows.value.filter((s) => s.status === '通话中').length, note: '实时并发', icon: 'phone-call', tone: 'purple' },
  { label: '今日接听', value: rows.value.reduce((sum, s) => sum + Number(s.calls || 0), 0), note: '坐席累计接听', icon: 'headphones', tone: 'orange' },
])

function tone(s) {
  if (s === '空闲') return 'success'
  if (s === '通话中') return 'primary'
  if (s === '小休') return 'warning'
  return 'neutral'
}

function openCreate() {
  editing.value = null
  Object.assign(form, { name: '', username: '', extension: '', group: '售后一组', role: '坐席', phone: '', sipPassword: '123456' })
  modalOpen.value = true
}

function openEdit(row) {
  editing.value = row
  Object.assign(form, row)
  // 编辑时留空表示不修改已有 SIP 密码
  form.sipPassword = ''
  modalOpen.value = true
}

async function save() {
  if (!form.name || !form.extension) {
    toast('请填写姓名与分机号', 'error')
    return
  }
  try {
    if (editing.value) {
      await api.callUpdate('seats', editing.value.id, { ...form })
    } else {
      await api.callCreate('seats', { ...form })
    }
    modalOpen.value = false
    toast('坐席信息已保存')
    await load()
  } catch (error) {
    toast(error.message || '坐席保存失败', 'error')
  }
}

async function checkin(row) {
  if (busyId.value) return
  busyId.value = row.id
  try {
    const result = await api.seatCheckin(row.id)
    const queueName = result?.queueName || row.group
    toast(`${row.name} 已上线，已加入 ${row.group}（队列 ${queueName}）`)
    await load()
  } catch (error) {
    toast(error.message || '上线失败，请检查分机注册状态', 'error')
  } finally {
    busyId.value = null
  }
}

async function checkout(row) {
  if (busyId.value) return
  if (!confirm(`确认将 ${row.name} 下线？下线后将不再接收 AI 转人工来电。`)) return
  busyId.value = row.id
  try {
    await api.seatCheckout(row.id)
    toast(`${row.name} 已下线`)
    await load()
  } catch (error) {
    toast(error.message || '下线失败', 'error')
  } finally {
    busyId.value = null
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="headphones" :size="20" /></div>
      <div>
        <h1>坐席配置</h1>
        <p>管理坐席账号、分机、所属坐席组与实时签入状态，支持手机坐席。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('已导出坐席状态快照')"><Icon name="download" :size="14" />导出</button>
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="15" />新增坐席</button>
      </div>
    </div>

    <div class="stat-row">
      <div v-for="s in stats" :key="s.label" class="card stat-card">
        <span class="stat-ico" :class="s.tone"><Icon :name="s.icon" :size="18" /></span>
        <div>
          <div class="stat-value">{{ s.value }}</div>
          <div class="stat-label">{{ s.label }}</div>
          <div class="stat-note">{{ s.note }}</div>
        </div>
      </div>
    </div>

    <section class="card">
      <div class="toolbar">
        <div class="filters">
          <div class="search-input">
            <Icon name="search" :size="15" />
            <input v-model="keyword" class="input" placeholder="搜索姓名 / 分机 / 坐席组" />
          </div>
          <select v-model="statusFilter" class="select">
            <option value="">全部状态</option><option>空闲</option><option>通话中</option><option>小休</option><option>离线</option>
          </select>
        </div>
        <div class="toolbar-right">
          <span class="badge badge-success"><span class="dot"></span>{{ stats[1].value }} 人在线</span>
        </div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr><th>坐席</th><th>分机</th><th>坐席组</th><th>角色</th><th>状态</th><th>登录时间</th><th>今日接听</th><th style="text-align: right">操作</th></tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="8" class="text-xs muted">正在从数据库加载坐席…</td>
            </tr>
            <tr v-for="s in filtered" :key="s.id">
              <td>
                <div class="inline">
                  <span class="avatar avatar-sm">{{ s.name.slice(0, 1) }}</span>
                  <div>
                    <div class="cell-main">{{ s.name }}</div>
                    <div class="cell-sub">@{{ s.username }}</div>
                  </div>
                </div>
              </td>
              <td><span class="mono strong">{{ s.extension }}</span></td>
              <td>{{ s.group }}</td>
              <td><span class="badge" :class="s.role === '班长' ? 'badge-purple' : 'badge-neutral'">{{ s.role }}</span></td>
              <td><span class="badge" :class="'badge-' + tone(s.status)"><span class="dot"></span>{{ s.status }}</span></td>
              <td class="text-xs muted">{{ s.loginAt }}</td>
              <td>
                <div class="strong">{{ s.calls }} 通</div>
                <div class="cell-sub">均长 {{ s.avg }}</div>
              </td>
              <td>
                <div class="table-actions">
                  <button v-if="s.status === '离线'" class="btn btn-sm btn-primary" :disabled="busyId === s.id" title="签入队列并上线" @click="checkin(s)">
                    <Icon name="log-in" :size="14" />{{ busyId === s.id ? '上线中' : '上线' }}
                  </button>
                  <button v-else class="btn btn-sm" :disabled="busyId === s.id" title="从队列签出并下线" @click="checkout(s)">
                    <Icon name="log-out" :size="14" />{{ busyId === s.id ? '下线中' : '下线' }}
                  </button>
                  <button class="icon-btn" title="编辑" @click="openEdit(s)"><Icon name="edit" :size="15" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="pagination"><span>共 {{ filtered.length }} 名坐席</span></div>
    </section>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑坐席' : '新增坐席' }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field"><label>姓名<span class="req">*</span></label><input v-model="form.name" class="input" /></div>
            <div class="field"><label>登录账号</label><input v-model="form.username" class="input" /></div>
            <div class="field"><label>分机号<span class="req">*</span></label><input v-model="form.extension" class="input" placeholder="1001" /></div>
            <div class="field"><label>SIP 注册密码</label><input v-model="form.sipPassword" class="input" type="password" placeholder="新增默认 123456；编辑留空不修改" /></div>
            <div class="field"><label>手机号</label><input v-model="form.phone" class="input" placeholder="用于手机坐席" /></div>
            <div class="field"><label>坐席组</label><select v-model="form.group" class="select"><option>售后一组</option><option>售后二组</option><option>售前咨询</option><option>技术支持</option><option>VIP 专线</option></select></div>
            <div class="field"><label>角色</label><select v-model="form.role" class="select"><option>坐席</option><option>班长</option><option>质检</option></select></div>
            <div class="field span-2"><label>接听模式</label><select class="select"><option>电脑软电话</option><option>手机坐席（呼转）</option><option>SIP 话机</option></select></div>
          </div>
          <div class="hint-box" style="margin-top: 14px">保存时会自动创建/补全同名 SIP 分机：新坐席默认注册密码 123456，编辑时留空则保持原密码。请先在 MicroSIP 用分机号注册，再在列表点击“上线”；系统会把分机加入坐席组对应的 Asterisk 队列，AI 转人工按该队列分配来电。</div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" @click="save">保存</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0; }
.stat-row { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-bottom: 14px; }
.stat-card { display: flex; gap: 12px; padding: 15px 18px; }
.stat-ico { width: 36px; height: 36px; border-radius: 9px; display: grid; place-items: center; flex-shrink: 0; }
.stat-ico.blue { background: var(--primary-soft); color: var(--primary); }
.stat-ico.green { background: var(--success-soft); color: var(--success); }
.stat-ico.purple { background: var(--purple-soft); color: var(--purple); }
.stat-ico.orange { background: var(--warning-soft); color: var(--warning); }
.stat-value { font-size: 21px; font-weight: 650; line-height: 1.2; }
.stat-label { font-size: 12px; color: var(--text-2); margin-top: 1px; }
.stat-note { font-size: 10.5px; color: var(--subtle); margin-top: 2px; }
.danger-hover:hover { color: var(--danger); background: var(--danger-soft); }
.req { color: var(--danger); margin-left: 3px; }
@media (max-width: 1000px) { .stat-row { grid-template-columns: 1fr 1fr; } }
</style>
