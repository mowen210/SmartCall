<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const loading = ref(false)
const saving = ref(false)
const savingRange = ref(false)
const ranges = ref([])
const groups = ref([])
const agents = ref([])
const currentAi = ref(false)
const serverTime = ref('')
const config = reactive({ enabled: true, queueGroup: '售后一组', agentId: '' })

const modalOpen = ref(false)
const editing = ref(null)
const form = reactive({ name: '', startTime: '00:00', endTime: '07:00', enabled: true })

const groupOptions = computed(() => {
  const names = new Set(groups.value.map((g) => g.name).filter(Boolean))
  if (config.queueGroup) names.add(config.queueGroup)
  return Array.from(names)
})

const agentOptions = computed(() => {
  const rows = agents.value.slice()
  if (config.agentId && !rows.some((agent) => String(agent.id) === String(config.agentId))) {
    rows.unshift({ id: config.agentId, name: '当前配置（智能体不存在）', enabled: false })
  }
  return rows
})

const selectedAgent = computed(() =>
  agentOptions.value.find((agent) => String(agent.id) === String(config.agentId || '')),
)

const enabledRanges = computed(() => ranges.value.filter((r) => r.enabled).length)
const currentLabel = computed(() => (currentAi.value ? 'AI 接听' : '人工坐席'))

function formatRange(row) {
  return row.endTime === '00:00'
    ? `${row.startTime} - 次日 00:00`
    : `${row.startTime} - ${row.endTime}`
}

async function load() {
  loading.value = true
  try {
    const data = await api.aiScheduleOverview()
    Object.assign(config, data.config || {})
    config.agentId = config.agentId ? String(config.agentId) : ''
    ranges.value = Array.isArray(data.ranges) ? data.ranges : []
    agents.value = Array.isArray(data.agents) ? data.agents : []
    currentAi.value = Boolean(data.currentAi)
    serverTime.value = data.currentTime || ''
    try {
      const groupRows = await api.callList('groups')
      groups.value = Array.isArray(groupRows) ? groupRows : []
    } catch {
      groups.value = []
    }
  } catch (error) {
    toast(error.message || 'AI 接听时段加载失败', 'error')
  } finally {
    loading.value = false
  }
}

async function saveConfig() {
  if (!config.queueGroup) {
    toast('请选择非 AI 时段的人工坐席组', 'error')
    return
  }
  saving.value = true
  try {
    const data = await api.aiScheduleSaveConfig({
      enabled: config.enabled,
      queueGroup: config.queueGroup,
      agentId: config.agentId || '',
    })
    Object.assign(config, data || {})
    toast('AI 接听策略已保存')
    await load()
  } catch (error) {
    toast(error.message || '保存失败', 'error')
  } finally {
    saving.value = false
  }
}

function openCreate() {
  editing.value = null
  Object.assign(form, { name: '', startTime: '00:00', endTime: '07:00', enabled: true })
  modalOpen.value = true
}

function openEdit(row) {
  editing.value = row
  Object.assign(form, {
    name: row.name || '',
    startTime: row.startTime || '00:00',
    endTime: row.endTime || '07:00',
    enabled: Boolean(row.enabled),
  })
  modalOpen.value = true
}

function applyPreset(start, end) {
  form.startTime = start
  form.endTime = end
}

async function saveRange() {
  if (!form.startTime || !form.endTime) {
    toast('请填写开始时间和结束时间', 'error')
    return
  }
  if (form.startTime === form.endTime) {
    toast('开始时间和结束时间不能相同', 'error')
    return
  }
  savingRange.value = true
  try {
    const payload = {
      name: form.name,
      startTime: form.startTime,
      endTime: form.endTime,
      enabled: form.enabled,
    }
    if (editing.value) {
      await api.aiScheduleUpdateRange(editing.value.id, payload)
    } else {
      await api.aiScheduleCreateRange(payload)
    }
    modalOpen.value = false
    toast(editing.value ? '时段已更新' : '时段已新增')
    await load()
  } catch (error) {
    toast(error.message || '时段保存失败', 'error')
  } finally {
    savingRange.value = false
  }
}

async function removeRange(row) {
  if (!window.confirm(`确认删除“${row.name || formatRange(row)}”？`)) return
  try {
    await api.aiScheduleDeleteRange(row.id)
    toast('时段已删除')
    await load()
  } catch (error) {
    toast(error.message || '删除失败', 'error')
  }
}

onMounted(load)
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="clock" :size="20" /></div>
      <div>
        <h1>AI 接听时段</h1>
        <p>设置哪些时间段由 AI 接听；不在时段内的呼入直接进入人工坐席队列。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="load"><Icon name="refresh" :size="15" />刷新</button>
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="15" />新增时段</button>
      </div>
    </div>

    <div class="grid-3" style="margin-bottom: 14px">
      <div class="card mini">
        <span class="mini-ico" :class="currentAi ? 'blue' : 'orange'">
          <Icon :name="currentAi ? 'bot' : 'headphones'" :size="18" />
        </span>
        <div>
          <div class="mini-val">{{ currentLabel }}</div>
          <div class="mini-label">当前接听方式 · 服务器时间 {{ serverTime || '--:--:--' }}</div>
        </div>
      </div>
      <div class="card mini">
        <span class="mini-ico green"><Icon name="calendar" :size="18" /></span>
        <div>
          <div class="mini-val">{{ enabledRanges }} / {{ ranges.length }}</div>
          <div class="mini-label">启用时段 / 全部时段</div>
        </div>
      </div>
      <div class="card mini">
        <span class="mini-ico blue"><Icon name="users" :size="18" /></span>
        <div>
          <div class="mini-val">{{ config.queueGroup || '未配置' }}</div>
          <div class="mini-label">非 AI 时段人工坐席组</div>
        </div>
      </div>
    </div>

    <section class="card" style="margin-bottom: 14px">
      <div class="card-head">
        <div>
          <div class="card-title">接听策略</div>
          <div class="card-subtitle">关闭后不再区分时段，所有呼入直接进入人工坐席组；开启后仅在下列时段内由 AI 接听。</div>
        </div>
        <button
          class="switch"
          :class="{ on: config.enabled }"
          style="margin-left: auto"
          :title="config.enabled ? '已启用' : '已停用'"
          @click="config.enabled = !config.enabled"
        ></button>
      </div>
      <div class="card-body">
        <div class="config-row">
          <div class="field config-field">
            <label>非 AI 时段转人工坐席组</label>
            <select v-model="config.queueGroup" class="select">
              <option v-if="!groupOptions.length" value="售后一组">售后一组</option>
              <option v-for="name in groupOptions" :key="name" :value="name">{{ name }}</option>
            </select>
            <div class="hint">关闭后所有呼入直接进入该队列；开启后仅非 AI 时段进入。</div>
          </div>
          <div class="field config-field">
            <label>默认 AI 接听智能体</label>
            <select v-model="config.agentId" class="select">
              <option value="">沿用拨号计划默认</option>
              <option
                v-for="agent in agentOptions"
                :key="agent.id"
                :value="String(agent.id)"
                :disabled="!agent.enabled"
              >
                {{ agent.name }}{{ agent.enabled ? '' : '（未启用）' }}
              </option>
            </select>
            <div class="hint">8000 等呼入由 AI 接听后优先使用该智能体；留空则使用拨号计划里的 agentId。<span v-if="selectedAgent && !selectedAgent.enabled"> 当前智能体未启用，请重新选择。</span></div>
          </div>
          <div class="config-action">
            <button class="btn btn-primary" :disabled="saving" @click="saveConfig">
              <Icon name="save" :size="15" />{{ saving ? '保存中…' : '保存策略' }}
            </button>
          </div>
        </div>
        <div class="strategy-tip">
          <Icon name="alert-circle" :size="15" />
          <span>AI 接听后如需转人工，仍由智能体在通话中征得客户同意后再转接；本页只控制“呼入时先由谁接”。</span>
        </div>
      </div>
    </section>

    <section class="card">
      <div class="card-head">
        <div>
          <div class="card-title">AI 接听时间段</div>
          <div class="card-subtitle">支持跨午夜，例如 20:00 - 00:00；时间以服务器本地时间为准。</div>
        </div>
        <button class="btn btn-sm" style="margin-left: auto" @click="openCreate">
          <Icon name="plus" :size="14" />新增
        </button>
      </div>
      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th>时段名称</th>
              <th>时间段</th>
              <th>接听方式</th>
              <th>状态</th>
              <th>更新时间</th>
              <th style="text-align: right">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="6" class="text-xs muted">正在加载 AI 接听时段…</td>
            </tr>
            <tr v-else-if="!ranges.length">
              <td colspan="6">
                <div class="empty">
                  <Icon name="clock" :size="28" />
                  <div>还没有配置时段，当前所有呼入仍由 AI 接听。</div>
                  <button class="btn btn-sm" style="margin-top: 12px" @click="openCreate">新增第一个时段</button>
                </div>
              </td>
            </tr>
            <tr v-for="row in ranges" :key="row.id">
              <td><div class="cell-main">{{ row.name || '未命名时段' }}</div></td>
              <td><span class="range-time"><Icon name="clock" :size="13" />{{ formatRange(row) }}</span></td>
              <td><span class="badge badge-info">AI 接听</span></td>
              <td><span class="badge" :class="'badge-' + (row.enabled ? 'success' : 'neutral')">{{ row.status }}</span></td>
              <td class="text-xs muted">{{ row.updatedAt || '—' }}</td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="编辑" @click="openEdit(row)"><Icon name="edit" :size="15" /></button>
                  <button class="icon-btn danger" title="删除" @click="removeRange(row)"><Icon name="trash" :size="15" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div class="schedule-note">
      <Icon name="alert-circle" :size="15" />
      <span>示例：00:00-07:00、20:00-00:00 两段启用后，其余时间（07:00-20:00）呼入会直接进入“{{ config.queueGroup || '售后一组' }}”人工队列。</span>
    </div>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑 AI 接听时段' : '新增 AI 接听时段' }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field span-2">
              <label>时段名称</label>
              <input v-model="form.name" class="input" placeholder="例如：夜间 AI 接听" />
            </div>
            <div class="field">
              <label>开始时间<span class="req">*</span></label>
              <input v-model="form.startTime" class="input" type="time" />
            </div>
            <div class="field">
              <label>结束时间<span class="req">*</span></label>
              <input v-model="form.endTime" class="input" type="time" />
              <div class="hint">结束为 00:00 表示到当天 24:00。</div>
            </div>
          </div>
          <div class="preset-row">
            <span class="text-xs muted">快捷：</span>
            <button class="preset" type="button" @click="applyPreset('00:00', '07:00')">00:00 - 07:00</button>
            <button class="preset" type="button" @click="applyPreset('20:00', '00:00')">20:00 - 00:00</button>
            <button class="preset" type="button" @click="applyPreset('22:00', '08:00')">22:00 - 08:00</button>
          </div>
          <div class="form-grid" style="margin-top: 14px">
            <div class="field span-2 switch-field">
              <div>
                <label style="margin: 0">启用该时段</label>
                <div class="hint">停用后该时段不参与判断，仍保留配置。</div>
              </div>
              <button class="switch" :class="{ on: form.enabled }" type="button" @click="form.enabled = !form.enabled"></button>
            </div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" :disabled="savingRange" @click="saveRange">
            {{ savingRange ? '保存中…' : '保存' }}
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0; }
.mini { display: flex; align-items: center; gap: 12px; padding: 14px 18px; }
.mini-ico { width: 36px; height: 36px; border-radius: 9px; display: grid; place-items: center; }
.mini-ico.blue { background: var(--primary-soft); color: var(--primary); }
.mini-ico.green { background: var(--success-soft); color: var(--success); }
.mini-ico.orange { background: var(--warning-soft); color: var(--warning); }
.mini-val { font-size: 19px; font-weight: 650; line-height: 1.25; }
.mini-label { font-size: 11.5px; color: var(--muted); }
.config-row { display: flex; align-items: flex-end; flex-wrap: wrap; gap: 20px; }
.config-field { flex: 1 1 260px; max-width: 420px; }
.config-action { padding-bottom: 2px; margin-left: auto; }
.strategy-tip { display: flex; align-items: flex-start; gap: 8px; margin-top: 18px; padding: 10px 12px; border-radius: 8px; background: var(--primary-soft); color: var(--text-2); font-size: 12.5px; line-height: 1.6; }
.strategy-tip svg { flex-shrink: 0; margin-top: 2px; color: var(--primary); }
.range-time { display: inline-flex; align-items: center; gap: 5px; font-variant-numeric: tabular-nums; font-weight: 600; color: var(--text); }
.range-time svg { color: var(--muted); }
.icon-btn.danger:hover { color: var(--danger); background: var(--danger-soft); }
.schedule-note { display: flex; align-items: flex-start; gap: 8px; margin-top: 14px; padding: 11px 14px; border: 1px dashed var(--border-strong); border-radius: 8px; color: var(--muted); font-size: 12.5px; line-height: 1.6; }
.schedule-note svg { flex-shrink: 0; margin-top: 2px; }
.req { color: var(--danger); margin-left: 3px; }
.preset-row { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; margin-top: 16px; }
.preset { border: 1px solid var(--border); background: var(--card); color: var(--text-2); border-radius: 999px; padding: 4px 10px; font-size: 12px; cursor: pointer; }
.preset:hover { border-color: var(--primary); color: var(--primary); }
.switch-field { display: flex; align-items: center; justify-content: space-between; padding: 12px 14px; border: 1px solid var(--border); border-radius: 8px; background: var(--bg-soft, #f8fafc); }
@media (max-width: 760px) {
  .config-row { align-items: stretch; flex-direction: column; }
  .config-field { max-width: none; }
}
</style>
