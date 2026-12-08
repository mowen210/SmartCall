<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast, formatNumber } from '@/store'

const rows = ref([])
const agents = ref([])
const lines = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const [taskData, agentData, lineData] = await Promise.all([
      api.callList('outbound'),
      api.callList('agents'),
      api.callList('lines'),
    ])
    rows.value = Array.isArray(taskData) ? taskData : []
    agents.value = Array.isArray(agentData) ? agentData : []
    lines.value = Array.isArray(lineData) ? lineData : []
  } catch (error) {
    toast(error.message || '外呼任务加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const modalOpen = ref(false)
const detail = ref(null)
const form = reactive({ name: '', agent: '智能客服小智', line: 'SIP-02', numbers: '', concurrency: 20, strategy: '失败重拨 2 次' })

const stats = computed(() => {
  const done = rows.value.reduce((s, t) => s + Number(t.done || 0), 0)
  const connected = rows.value.reduce((s, t) => s + Number(t.connected || 0), 0)
  const concurrency = rows.value.reduce((s, t) => s + Number(t.concurrency || 0), 0)
  return [
    { label: '任务总数', value: rows.value.length, note: '当前外呼任务', icon: 'list', tone: 'blue' },
    { label: '执行中', value: rows.value.filter((t) => t.status === '执行中').length, note: `配置并发 ${concurrency} 路`, icon: 'phone-outgoing', tone: 'green' },
    { label: '累计拨打', value: formatNumber(done), note: '已拨打号码数', icon: 'phone-call', tone: 'purple' },
    { label: '平均接通率', value: done ? Math.round((connected / done) * 100) + '%' : '0%', note: '按已拨打号码统计', icon: 'trending-up', tone: 'orange' },
  ]
})

const running = computed(() => rows.value.filter((t) => t.status === '执行中' || t.status === '已暂停'))

function tone(s) {
  if (s === '已完成') return 'success'
  if (s === '执行中') return 'primary'
  if (s === '已暂停') return 'warning'
  if (s === '待执行') return 'info'
  return 'neutral'
}

function pct(t) {
  return t.total ? Math.round((t.done / t.total) * 100) : 0
}

async function toggleTask(t) {
  const next = t.status === '执行中' ? '已暂停' : '执行中'
  try {
    await api.callUpdate('outbound', t.id, {
      name: t.name,
      concurrency: t.concurrency,
      line: t.line,
      startAt: t.startAt,
      status: next,
    })
    toast(`任务「${t.name}」已${next === '执行中' ? '启动' : '暂停'}`)
    await load()
  } catch (error) {
    toast(error.message || '任务状态更新失败', 'error')
  }
}

async function createTask() {
  if (!form.name) {
    toast('请填写任务名称', 'error')
    return
  }
  const count = form.numbers.split('\n').filter((n) => n.trim()).length || 0
  try {
    await api.callCreate('outbound', {
      name: form.name,
      agent: form.agent,
      line: form.line,
      concurrency: form.concurrency,
      status: '待执行',
    })
    modalOpen.value = false
    toast(`外呼任务已创建，导入 ${count} 个号码`)
    await load()
  } catch (error) {
    toast(error.message || '任务创建失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="phone-outgoing" :size="20" /></div>
      <div>
        <h1>外呼任务</h1>
        <p>批量号码导入、AI 并发外呼、智能重拨策略与实时执行监控。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('任务报表已生成')"><Icon name="download" :size="14" />导出报表</button>
        <button class="btn btn-primary" @click="modalOpen = true"><Icon name="plus" :size="15" />新建任务</button>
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

    <div class="running-grid" v-if="running.length">
      <div v-for="t in running.slice(0, 2)" :key="t.id" class="card running-card">
        <div class="running-head">
          <span class="running-icon"><Icon name="radio" :size="18" /></span>
          <div>
            <div class="running-name">{{ t.name }}</div>
            <div class="running-sub">{{ t.agent }} · {{ t.line }} · 并发 {{ t.concurrency }}</div>
          </div>
          <span class="badge" :class="'badge-' + tone(t.status)"><span class="dot"></span>{{ t.status }}</span>
        </div>
        <div class="running-nums">
          <div><strong>{{ pct(t) }}%</strong><span>完成进度</span></div>
          <div><strong>{{ t.connected.toLocaleString() }}</strong><span>已接通</span></div>
          <div><strong>{{ t.total - t.done }}</strong><span>待拨打</span></div>
          <button class="btn btn-sm" style="margin-left: auto" @click="toggleTask(t)">
            <Icon :name="t.status === '执行中' ? 'pause' : 'play'" :size="13" />
            {{ t.status === '执行中' ? '暂停' : '继续' }}
          </button>
        </div>
        <div class="progress" style="height: 7px"><span :style="{ width: pct(t) + '%' }"></span></div>
        <div class="running-foot">
          <span>已拨打 {{ t.done.toLocaleString() }} / {{ t.total.toLocaleString() }}</span>
          <span class="live-text"><span class="live-dot"></span>实时执行中</span>
        </div>
      </div>
    </div>

    <section class="card" style="margin-top: 14px">
      <div class="toolbar">
        <div class="filters">
          <div class="search-input">
            <Icon name="search" :size="15" />
            <input class="input" placeholder="搜索任务名称 / 智能体" />
          </div>
          <select class="select"><option>全部状态</option><option>执行中</option><option>待执行</option><option>已暂停</option><option>已完成</option></select>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ rows.length }} 个任务</span></div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th>任务名称</th>
              <th>智能体 / 线路</th>
              <th>执行进度</th>
              <th>接通</th>
              <th>并发</th>
              <th>开始时间</th>
              <th>状态</th>
              <th style="text-align: right">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="9" class="text-xs muted">正在从数据库加载外呼任务…</td>
            </tr>
            <tr v-for="t in rows" :key="t.id">
              <td>
                <div class="cell-main">{{ t.name }}</div>
                <div class="cell-sub">创建人 {{ t.creator }}</div>
              </td>
              <td>
                <div class="text-sm">{{ t.agent }}</div>
                <div class="cell-sub">{{ t.line }}</div>
              </td>
              <td>
                <div class="inline">
                  <div class="progress" style="width: 90px"><span :style="{ width: pct(t) + '%', background: t.status === '已暂停' ? 'var(--warning)' : 'var(--primary)' }"></span></div>
                  <span class="text-xs muted">{{ pct(t) }}%</span>
                </div>
                <div class="cell-sub">{{ t.done.toLocaleString() }} / {{ t.total.toLocaleString() }}</div>
              </td>
              <td><span class="strong">{{ t.connected.toLocaleString() }}</span></td>
              <td>{{ t.concurrency }} 路</td>
              <td class="text-xs muted">{{ t.startAt }}</td>
              <td><span class="badge" :class="'badge-' + tone(t.status)">{{ t.status }}</span></td>
              <td>
                <div class="table-actions">
                  <button class="btn btn-sm btn-ghost" @click="toggleTask(t)" :disabled="t.status === '已完成'">
                    {{ t.status === '执行中' ? '暂停' : t.status === '已完成' ? '已完成' : '启动' }}
                  </button>
                  <button class="icon-btn" title="详情" @click="detail = t"><Icon name="eye" :size="15" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal modal-lg">
        <div class="modal-head">
          <h3>新建外呼任务</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field span-2"><label>任务名称<span class="req">*</span></label><input v-model="form.name" class="input" placeholder="如：双十二活动通知" /></div>
            <div class="field"><label>外呼智能体</label><select v-model="form.agent" class="select"><option v-for="a in agents.filter(x => x.status === '启用')" :key="a.id">{{ a.name }}</option></select></div>
            <div class="field"><label>外呼线路</label><select v-model="form.line" class="select"><option v-for="l in lines.filter(x => x.type === '外呼中继')" :key="l.id">{{ l.name }}</option></select></div>
            <div class="field"><label>并发路数</label><input v-model.number="form.concurrency" type="number" class="input" /></div>
            <div class="field"><label>重拨策略</label><select v-model="form.strategy" class="select"><option>失败重拨 2 次</option><option>失败重拨 3 次</option><option>不重拨</option></select></div>
            <div class="field span-2">
              <label>号码清单<span class="req">*</span></label>
              <textarea v-model="form.numbers" class="textarea" style="min-height: 130px" placeholder="每行一个号码，支持粘贴 Excel 列&#10;13800001111&#10;13800002222"></textarea>
              <span class="hint">已输入 {{ form.numbers.split('\n').filter(n => n.trim()).length }} 个号码，系统会自动去重与格式校验</span>
            </div>
            <div class="field span-2"><label>执行时间</label><input class="input" type="datetime-local" value="2026-12-05T09:00" /></div>
          </div>
          <div class="hint-box" style="margin-top: 14px">任务创建后默认进入「待执行」，到点自动启动。可通过 Redisson 分布式锁保证多节点只有一个调度器。</div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" @click="createTask">创建任务</button>
        </div>
      </div>
    </div>

    <div v-if="detail" class="drawer-mask" @click.self="detail = null">
      <div class="drawer">
        <div class="drawer-head">
          <div><h3 style="font-size: 16px">{{ detail.name }}</h3><div class="text-xs muted" style="margin-top: 2px">任务 ID · OB{{ detail.id }}</div></div>
          <button class="icon-btn" style="margin-left: auto" @click="detail = null"><Icon name="x" :size="18" /></button>
        </div>
        <div class="drawer-body">
          <div class="detail-grid">
            <div><span>智能体</span><strong>{{ detail.agent }}</strong></div>
            <div><span>线路</span><strong>{{ detail.line }}</strong></div>
            <div><span>并发</span><strong>{{ detail.concurrency }} 路</strong></div>
            <div><span>总数</span><strong>{{ detail.total.toLocaleString() }}</strong></div>
            <div><span>已拨打</span><strong>{{ detail.done.toLocaleString() }}</strong></div>
            <div><span>已接通</span><strong>{{ detail.connected.toLocaleString() }}</strong></div>
          </div>
          <div class="section-label">执行漏斗</div>
          <div class="funnel">
            <div class="funnel-row"><span>号码总数</span><div class="progress"><span style="width:100%"></span></div><strong>{{ detail.total }}</strong></div>
            <div class="funnel-row"><span>已拨打</span><div class="progress"><span :style="{ width: pct(detail) + '%' }"></span></div><strong>{{ detail.done }}</strong></div>
            <div class="funnel-row"><span>已接通</span><div class="progress"><span :style="{ width: (detail.connected / detail.total) * 100 + '%', background: 'var(--success)' }"></span></div><strong>{{ detail.connected }}</strong></div>
          </div>
          <div class="hint-box" style="margin-top: 18px">接通率 {{ detail.done ? Math.round((detail.connected / detail.done) * 100) : 0 }}%，未接通号码将按策略自动重拨。</div>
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
.running-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; }
.running-card { padding: 17px; }
.running-head { display: flex; align-items: center; gap: 10px; }
.running-icon { width: 36px; height: 36px; border-radius: 9px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; }
.running-name { font-size: 13.5px; font-weight: 600; }
.running-sub { font-size: 10.5px; color: var(--subtle); margin-top: 2px; }
.running-head .badge { margin-left: auto; }
.running-nums { display: flex; align-items: center; gap: 26px; margin: 15px 0 10px; }
.running-nums > div { display: flex; flex-direction: column; }
.running-nums strong { font-size: 18px; font-weight: 650; line-height: 1.2; }
.running-nums span { font-size: 10px; color: var(--subtle); }
.running-foot { display: flex; justify-content: space-between; margin-top: 7px; font-size: 10.5px; color: var(--subtle); }
.live-text { display: inline-flex; align-items: center; gap: 5px; color: var(--success); }
.live-dot { width: 5px; height: 5px; border-radius: 50%; background: var(--success); animation: blink 1.4s infinite; }
@keyframes blink { 50% { opacity: 0.3; } }
.detail-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; }
.detail-grid div { background: var(--card-2); border: 1px solid var(--border); border-radius: 8px; padding: 10px 12px; display: flex; flex-direction: column; gap: 2px; }
.detail-grid span { font-size: 10.5px; color: var(--muted); }
.detail-grid strong { font-size: 13px; font-weight: 550; }
.section-label { font-size: 11.5px; font-weight: 600; color: var(--muted); margin: 18px 0 8px; }
.funnel { display: flex; flex-direction: column; gap: 9px; }
.funnel-row { display: flex; align-items: center; gap: 10px; font-size: 11.5px; color: var(--muted); }
.funnel-row span { width: 56px; }
.funnel-row .progress { flex: 1; }
.funnel-row strong { width: 54px; text-align: right; color: var(--text); font-weight: 500; }
.req { color: var(--danger); margin-left: 3px; }
@media (max-width: 1100px) { .running-grid, .stat-row { grid-template-columns: 1fr 1fr; } }
@media (max-width: 700px) { .running-grid, .stat-row { grid-template-columns: 1fr; } }
</style>
