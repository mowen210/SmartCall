<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('seatCalls')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '坐席通话加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const keyword = ref('')
const statusFilter = ref('')
const detail = ref(null)
const playing = ref(false)
const progress = ref(0)
let timer

const filtered = computed(() =>
  rows.value.filter((r) => {
    if (statusFilter.value && r.status !== statusFilter.value) return false
    if (keyword.value && !`${r.phone}${r.seat}${r.extension}`.includes(keyword.value)) return false
    return true
  }),
)

const stats = computed(() => [
  { label: '今日坐席通话', value: rows.value.length, note: '数据来自 call_info 表', icon: 'phone-incoming', tone: 'blue' },
  { label: '通话中', value: rows.value.filter((r) => r.status === '通话中').length, note: '实时并发', icon: 'clock', tone: 'green' },
  { label: '已解决', value: rows.value.filter((r) => r.result === '已解决').length, note: '按挂断结果统计', icon: 'check-circle', tone: 'purple' },
  { label: '未接通/未解决', value: rows.value.filter((r) => r.result !== '已解决').length, note: '待跟进', icon: 'shield-check', tone: 'orange' },
])

function tone(s) {
  if (s === '已结束') return 'success'
  if (s === '未接通') return 'danger'
  return 'primary'
}

function openDetail(row) {
  detail.value = row
  progress.value = 0
  playing.value = false
}

function togglePlay() {
  if (playing.value) {
    playing.value = false
    clearInterval(timer)
    return
  }
  playing.value = true
  timer = setInterval(() => {
    progress.value += 1.6
    if (progress.value >= 100) {
      progress.value = 100
      playing.value = false
      clearInterval(timer)
    }
  }, 160)
}

function closeDetail() {
  detail.value = null
  playing.value = false
  clearInterval(timer)
}

onUnmounted(() => clearInterval(timer))
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="phone-incoming" :size="20" /></div>
      <div>
        <h1>坐席通话</h1>
        <p>查看坐席接听明细、通话录音与质检结果，支持按坐席与结果筛选。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('已导出坐席通话明细')"><Icon name="download" :size="14" />导出</button>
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
            <input v-model="keyword" class="input" placeholder="搜索号码 / 坐席 / 分机" />
          </div>
          <select v-model="statusFilter" class="select">
            <option value="">全部状态</option><option>通话中</option><option>已结束</option><option>未接通</option>
          </select>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ filtered.length }} 条</span></div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr><th>号码</th><th>坐席</th><th>方向</th><th>开始时间</th><th>时长</th><th>状态</th><th>处理结果</th><th style="text-align: right">操作</th></tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="8" class="text-xs muted">正在从数据库加载坐席通话…</td>
            </tr>
            <tr v-for="r in filtered" :key="r.id">
              <td><div class="mono strong">{{ r.phone }}</div><div class="cell-sub mono">{{ r.callId }}</div></td>
              <td><div class="text-sm">{{ r.seat }}</div><div class="cell-sub">分机 {{ r.extension }}</div></td>
              <td>
                <span class="badge" :class="r.direction === '呼入' ? 'badge-success' : 'badge-primary'">
                  <Icon :name="r.direction === '呼入' ? 'phone-incoming' : 'phone-outgoing'" :size="11" />{{ r.direction }}
                </span>
              </td>
              <td class="text-xs muted">{{ r.startAt }}</td>
              <td class="mono">{{ r.duration }}</td>
              <td><span class="badge" :class="'badge-' + tone(r.status)">{{ r.status }}</span></td>
              <td><span class="badge" :class="r.result === '已解决' ? 'badge-success' : r.result === '待跟进' ? 'badge-warning' : 'badge-neutral'">{{ r.result }}</span></td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="播放" @click="openDetail(r); togglePlay()"><Icon name="play" :size="14" /></button>
                  <button class="btn btn-sm btn-ghost" @click="openDetail(r)">质检</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div v-if="detail" class="drawer-mask" @click.self="closeDetail">
      <div class="drawer">
        <div class="drawer-head">
          <div><h3 style="font-size: 16px">{{ detail.phone }}</h3><div class="text-xs muted" style="margin-top: 2px">{{ detail.callId }}</div></div>
          <button class="icon-btn" style="margin-left: auto" @click="closeDetail"><Icon name="x" :size="18" /></button>
        </div>
        <div class="drawer-body">
          <div class="player">
            <button class="play" @click="togglePlay"><Icon :name="playing ? 'pause' : 'play'" :size="16" /></button>
            <div class="wave"><span v-for="i in 30" :key="i" :style="{ height: 25 + ((i * 37) % 70) + '%' }" :class="{ on: playing }"></span></div>
            <span class="mono text-xs">{{ detail.duration }}</span>
          </div>
          <div class="progress" style="margin-top: 10px"><span :style="{ width: progress + '%' }"></span></div>
          <div class="info-grid">
            <div><span>坐席</span><strong>{{ detail.seat }}</strong></div>
            <div><span>分机</span><strong>{{ detail.extension }}</strong></div>
            <div><span>方向</span><strong>{{ detail.direction }}</strong></div>
            <div><span>开始时间</span><strong>{{ detail.startAt }}</strong></div>
            <div><span>处理结果</span><strong>{{ detail.result }}</strong></div>
            <div><span>质检评分</span><strong class="score">96 分</strong></div>
          </div>
          <div class="section-label">AI 质检建议</div>
          <div class="qc-box">
            <div class="qc-item good"><Icon name="check-circle" :size="14" />开场白规范，身份核验完整</div>
            <div class="qc-item good"><Icon name="check-circle" :size="14" />准确识别客户诉求并给出解决方案</div>
            <div class="qc-item warn"><Icon name="alert-circle" :size="14" />结束语语速偏快，建议放慢并确认客户是否还有其他问题</div>
          </div>
        </div>
        <div class="drawer-foot">
          <button class="btn" @click="toast('录音下载已开始')"><Icon name="download" :size="14" />下载录音</button>
          <button class="btn btn-primary" style="margin-left: auto" @click="closeDetail">关闭</button>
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
.player { display: flex; align-items: center; gap: 10px; background: var(--card-2); border: 1px solid var(--border); border-radius: 9px; padding: 10px 12px; }
.play { width: 32px; height: 32px; border-radius: 50%; border: 0; background: var(--primary); color: #fff; display: grid; place-items: center; }
.wave { flex: 1; height: 30px; display: flex; align-items: center; gap: 2px; }
.wave span { flex: 1; border-radius: 1px; background: rgba(47, 107, 255, 0.3); }
.wave span.on { animation: w 0.9s infinite alternate; background: var(--primary); }
@keyframes w { from { transform: scaleY(0.55); } to { transform: scaleY(1); } }
.info-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 9px; margin-top: 16px; }
.info-grid div { background: var(--card-2); border: 1px solid var(--border); border-radius: 8px; padding: 9px 11px; display: flex; flex-direction: column; gap: 2px; }
.info-grid span { font-size: 10.5px; color: var(--muted); }
.info-grid strong { font-size: 12.5px; font-weight: 500; }
.score { color: var(--success); }
.section-label { font-size: 11.5px; font-weight: 600; color: var(--muted); margin: 18px 0 8px; }
.qc-box { display: flex; flex-direction: column; gap: 8px; }
.qc-item { display: flex; align-items: flex-start; gap: 7px; font-size: 12px; padding: 9px 11px; border-radius: 8px; line-height: 1.5; }
.qc-item.good { background: var(--success-soft); color: var(--success); }
.qc-item.warn { background: var(--warning-soft); color: var(--warning); }
.qc-item svg { margin-top: 1px; }
.drawer-foot { display: flex; padding: 14px 22px; border-top: 1px solid var(--border); }
@media (max-width: 1000px) { .stat-row { grid-template-columns: 1fr 1fr; } }
</style>
