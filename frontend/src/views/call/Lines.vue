<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('lines')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '线路加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const modalOpen = ref(false)
const editing = ref(null)
const form = reactive({ name: '', number: '', host: '', port: 5060, protocol: 'UDP', type: '呼入中继', channels: 30 })

const channelUsage = computed(() => {
  const total = rows.value.reduce((sum, l) => sum + Number(l.channels || 0), 0)
  if (!total) return '0%'
  const used = rows.value.reduce((sum, l) => sum + Number(l.used || 0), 0)
  return Math.round((used / total) * 100) + '%'
})

const stats = computed(() => [
  { label: '线路总数', value: rows.value.length, note: '已配置 SIP 中继', icon: 'phone-call', tone: 'blue' },
  { label: '在线线路', value: rows.value.filter((l) => l.status === '在线').length, note: '注册状态正常', icon: 'wifi', tone: 'green' },
  { label: '通道使用率', value: channelUsage.value, note: '实时并发占用', icon: 'activity', tone: 'purple' },
  { label: '已用通道', value: rows.value.reduce((sum, l) => sum + Number(l.used || 0), 0), note: '当前并发数', icon: 'trending-up', tone: 'orange' },
])

function tone(s) {
  if (s === '在线') return 'success'
  if (s === '异常') return 'danger'
  return 'warning'
}

function openCreate() {
  editing.value = null
  Object.assign(form, { name: '', number: '', host: '', port: 5060, protocol: 'UDP', type: '呼入中继', channels: 30 })
  modalOpen.value = true
}

function openEdit(row) {
  editing.value = row
  Object.assign(form, row)
  modalOpen.value = true
}

async function save() {
  if (!form.name || !form.number || !form.host) {
    toast('请填写线路名称、号码与主机地址', 'error')
    return
  }
  try {
    if (editing.value) {
      await api.callUpdate('lines', editing.value.id, { ...form })
      toast('线路配置已保存')
    } else {
      await api.callCreate('lines', { ...form })
      toast('线路已创建')
    }
    modalOpen.value = false
    await load()
  } catch (error) {
    toast(error.message || '线路保存失败', 'error')
  }
}

async function remove(row) {
  if (!confirm(`确认删除线路 ${row.name}？`)) return
  try {
    await api.callDelete('lines', row.id)
    toast('线路已删除')
    await load()
  } catch (error) {
    toast(error.message || '删除失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="phone-call" :size="20" /></div>
      <div>
        <h1>线路管理</h1>
        <p>SIP 中继线路注册、通道容量与实时状态监控，支持 UDP / TCP / TLS。</p>
      </div>
      <div class="page-actions">
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="15" />新增线路</button>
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
            <input class="input" placeholder="搜索线路名称 / 号码 / 主机" />
          </div>
          <select class="select"><option>全部类型</option><option>呼入中继</option><option>外呼中继</option><option>备份线路</option></select>
        </div>
        <div class="toolbar-right">
          <span class="badge badge-success"><span class="dot"></span>{{ stats[1].value }} 条在线</span>
        </div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th>线路</th>
              <th>类型</th>
              <th>主机地址</th>
              <th>协议</th>
              <th>通道占用</th>
              <th>注册时间</th>
              <th>状态</th>
              <th style="text-align: right">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td :colspan="8" class="text-xs muted">正在从数据库加载线路…</td>
            </tr>
            <tr v-for="l in rows" :key="l.id">
              <td>
                <div class="cell-main">{{ l.name }}</div>
                <div class="cell-sub mono">{{ l.number }}</div>
              </td>
              <td><span class="badge badge-neutral">{{ l.type }}</span></td>
              <td><span class="mono">{{ l.host }}:{{ l.port }}</span></td>
              <td><span class="badge" :class="l.protocol === 'TLS' ? 'badge-success' : l.protocol === 'TCP' ? 'badge-info' : 'badge-neutral'">{{ l.protocol }}</span></td>
              <td>
                <div class="inline">
                  <div class="progress" style="width: 80px"><span :style="{ width: (l.used / l.channels) * 100 + '%' }"></span></div>
                  <span class="text-xs muted">{{ l.used }}/{{ l.channels }}</span>
                </div>
              </td>
              <td class="text-xs muted">{{ l.registerAt }}</td>
              <td><span class="badge" :class="'badge-' + tone(l.status)"><span class="dot"></span>{{ l.status }}</span></td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="编辑" @click="openEdit(l)"><Icon name="edit" :size="15" /></button>
                  <button class="icon-btn danger-hover" title="删除" @click="remove(l)"><Icon name="trash" :size="15" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="pagination"><span>共 {{ rows.length }} 条线路</span></div>
    </section>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑线路' : '新增 SIP 线路' }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field"><label>线路名称<span class="req">*</span></label><input v-model="form.name" class="input" placeholder="如 SIP-07" /></div>
            <div class="field"><label>线路号码<span class="req">*</span></label><input v-model="form.number" class="input" placeholder="400-800-1024" /></div>
            <div class="field"><label>主机地址<span class="req">*</span></label><input v-model="form.host" class="input" placeholder="sip.qidiangk.com" /></div>
            <div class="field"><label>端口</label><input v-model="form.port" type="number" class="input" /></div>
            <div class="field">
              <label>传输协议</label>
              <select v-model="form.protocol" class="select"><option>UDP</option><option>TCP</option><option>TLS</option></select>
            </div>
            <div class="field">
              <label>线路类型</label>
              <select v-model="form.type" class="select"><option>呼入中继</option><option>外呼中继</option><option>备份线路</option><option>测试线路</option></select>
            </div>
            <div class="field"><label>最大通道数</label><input v-model="form.channels" type="number" class="input" /></div>
            <div class="field"><label>注册账号</label><input class="input" placeholder="可选" /></div>
          </div>
          <div class="hint-box" style="margin-top: 14px">保存后系统将自动发起 SIP REGISTER，注册失败会进入告警并自动切换备份线路。</div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" @click="save">保存配置</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon {
  width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0;
}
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
