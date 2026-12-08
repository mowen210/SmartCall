<script setup>
import { computed, onMounted, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('seatMiss')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '呼损数据加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const tab = ref('all')

const filtered = computed(() => (tab.value === 'all' ? rows.value : rows.value.filter((r) => r.callback === (tab.value === 'done' ? '已回拨' : '未回拨'))))

const stats = computed(() => {
  const total = rows.value.length
  const called = rows.value.filter((r) => r.callback === '已回拨').length
  return [
    { label: '今日呼损', value: total, note: '当前查询结果', icon: 'phone-missed', tone: 'blue' },
    { label: '排队超时', value: rows.value.filter((r) => r.reason === '排队超时').length, note: '等待超时挂断', icon: 'clock', tone: 'orange' },
    { label: '坐席全忙', value: rows.value.filter((r) => r.reason === '坐席全忙').length, note: '建议增加坐席', icon: 'users', tone: 'purple' },
    { label: '已回拨', value: called, note: total ? `回拨率 ${Math.round((called / total) * 100)}%` : '暂无呼损', icon: 'phone-outgoing', tone: 'green' },
  ]
})

function tone(reason) {
  if (reason === '坐席全忙') return 'danger'
  if (reason === '排队超时') return 'warning'
  if (reason === '无可用坐席') return 'danger'
  return 'neutral'
}

async function callback(row) {
  if (row.callback === '已回拨') {
    toast('该呼损已回拨', 'info')
    return
  }
  try {
    await api.callUpdate('seatMiss', row.id, { callback: '已回拨' })
    toast(`正在回拨 ${row.phone} …`)
    await load()
  } catch (error) {
    toast(error.message || '回拨状态更新失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="phone-missed" :size="20" /></div>
      <div>
        <h1>坐席呼损</h1>
        <p>分析排队放弃、超时与坐席全忙导致的呼损，支持一键回拨与归因。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('已创建回拨任务：未回拨号码共 ' + rows.filter(r => r.callback === '未回拨').length + ' 个')">
          <Icon name="phone-outgoing" :size="14" />批量回拨
        </button>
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
        <div class="segmented">
          <button :class="{ active: tab === 'all' }" @click="tab = 'all'">全部呼损</button>
          <button :class="{ active: tab === 'todo' }" @click="tab = 'todo'">未回拨</button>
          <button :class="{ active: tab === 'done' }" @click="tab = 'done'">已回拨</button>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ filtered.length }} 条</span></div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr><th>来电号码</th><th>坐席组</th><th>排队时长</th><th>振铃时长</th><th>呼损原因</th><th>发生时间</th><th>回拨状态</th><th style="text-align: right">操作</th></tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="8" class="text-xs muted">正在从数据库加载呼损记录…</td>
            </tr>
            <tr v-for="r in filtered" :key="r.id">
              <td><div class="mono strong">{{ r.phone }}</div><div class="cell-sub mono">{{ r.callId }}</div></td>
              <td>{{ r.group }}</td>
              <td><span class="mono" :class="{ danger: parseInt(r.queueWait) > 90 }">{{ r.queueWait }}</span></td>
              <td class="mono">{{ r.ringTime }}</td>
              <td><span class="badge" :class="'badge-' + tone(r.reason)">{{ r.reason }}</span></td>
              <td class="text-xs muted">{{ r.happenAt }}</td>
              <td>
                <span class="badge" :class="r.callback === '已回拨' ? 'badge-success' : 'badge-warning'">
                  <Icon :name="r.callback === '已回拨' ? 'check-circle' : 'clock'" :size="11" />{{ r.callback }}
                </span>
              </td>
              <td>
                <div class="table-actions">
                  <button class="btn btn-sm btn-ghost" :disabled="r.callback === '已回拨'" @click="callback(r)">
                    <Icon name="phone-outgoing" :size="12" />回拨
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>
  </div>
</template>

<style scoped>
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--danger-soft); color: var(--danger); display: grid; place-items: center; flex-shrink: 0; }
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
.danger { color: var(--danger); }
@media (max-width: 1000px) { .stat-row { grid-template-columns: 1fr 1fr; } }
</style>
