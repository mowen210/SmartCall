<script setup>
import { computed, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { resourceConfigs } from '@/data/resources'
import { api } from '@/api'
import { toast, formatNumber } from '@/store'

const route = useRoute()
const config = computed(() => resourceConfigs[route.meta.config] || resourceConfigs.tenant)
const moduleKey = computed(() => route.meta.config || 'tenant')
const rows = ref([])
const loading = ref(false)
const keyword = ref('')
const statusFilter = ref('')
const page = ref(1)
const pageSize = 8
const modalOpen = ref(false)
const detailOpen = ref(false)
const editing = ref(null)
const form = reactive({})
const current = ref(null)
const confirmTarget = ref(null)

async function load() {
  loading.value = true
  try {
    const data = await api.resourceList(moduleKey.value)
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    rows.value = []
    toast(error.message || '数据加载失败', 'error')
  } finally {
    loading.value = false
  }
}

watch(
  moduleKey,
  () => {
    keyword.value = ''
    statusFilter.value = ''
    page.value = 1
    load()
  },
  { immediate: true },
)

const statusColumn = computed(() => config.value.columns.find((c) => c.key === 'status'))
const statusOptions = computed(() => {
  if (!statusColumn.value) return []
  return [...new Set(rows.value.map((r) => r.status))].filter(Boolean)
})

const filtered = computed(() => {
  const q = keyword.value.trim().toLowerCase()
  return rows.value.filter((row) => {
    if (statusFilter.value && row.status !== statusFilter.value) return false
    if (!q) return true
    return Object.values(row).some((v) => String(v).toLowerCase().includes(q))
  })
})

const paged = computed(() => filtered.value.slice((page.value - 1) * pageSize, page.value * pageSize))
const totalPages = computed(() => Math.max(1, Math.ceil(filtered.value.length / pageSize)))
const visiblePages = computed(() => {
  const total = totalPages.value
  if (total <= 7) return Array.from({ length: total }, (_, i) => i + 1)
  const start = Math.max(1, Math.min(page.value - 3, total - 6))
  return Array.from({ length: 7 }, (_, i) => start + i)
})

const stats = computed(() => {
  const total = rows.value.length
  const good = rows.value.filter((r) => /正常|在线|健康|启用|成功/.test(r.status || '')).length
  const warn = rows.value.filter((r) => /告警|异常|停用|失败|限流|到期|放弃/.test(r.status || '')).length
  return [
    { label: '记录总数', value: total, tone: 'blue', icon: config.value.icon },
    { label: '运行正常', value: good, tone: 'green', icon: 'check-circle' },
    { label: '需关注', value: warn, tone: 'orange', icon: 'alert-circle' },
  ]
})

function toneFor(value = '') {
  if (/正常|在线|健康|启用|已完成|已解决|成功|已回拨/.test(value)) return 'success'
  if (/异常|停用|告警|限流中|失败|放弃|拒绝/.test(value)) return 'danger'
  if (/到期|待|小休|暂停|跟进|升级|未接通|未回拨/.test(value)) return 'warning'
  if (/通话中|执行中|新建|转换/.test(value)) return 'primary'
  if (/菜单|省级|文本|数字/.test(value)) return 'info'
  return 'neutral'
}

function openCreate() {
  editing.value = null
  Object.keys(form).forEach((k) => delete form[k])
  config.value.fields?.forEach((f) => {
    form[f.key] = f.type === 'number' ? 0 : f.type === 'select' ? f.options?.[0] || '' : ''
  })
  modalOpen.value = true
}

function openEdit(row) {
  editing.value = row
  Object.keys(form).forEach((k) => delete form[k])
  config.value.fields?.forEach((f) => {
    form[f.key] = row[f.key] ?? ''
  })
  modalOpen.value = true
}

function openDetail(row) {
  current.value = row
  detailOpen.value = true
}

async function save() {
  for (const f of config.value.fields || []) {
    if (f.required && !String(form[f.key] ?? '').trim()) {
      toast(`请填写${f.label}`, 'error')
      return
    }
  }
  const payload = { ...form }
  try {
    if (editing.value) {
      await api.resourceUpdate(moduleKey.value, editing.value.id, payload)
      toast('保存成功')
    } else {
      await api.resourceCreate(moduleKey.value, payload)
      toast('创建成功')
    }
    modalOpen.value = false
    page.value = 1
    await load()
  } catch (error) {
    toast(error.message || '保存失败', 'error')
  }
}

function askDelete(row) {
  confirmTarget.value = row
}

async function doDelete() {
  try {
    await api.resourceDelete(moduleKey.value, confirmTarget.value.id)
    toast('删除成功')
    confirmTarget.value = null
    await load()
    if (paged.value.length === 0 && page.value > 1) page.value -= 1
  } catch (error) {
    toast(error.message || '删除失败', 'error')
  }
}

function exportData() {
  const cols = config.value.columns
  const header = cols.map((c) => c.label).join(',')
  const body = filtered.value
    .map((r) => cols.map((c) => `"${String(r[c.key] ?? '').replace(/"/g, '""')}"`).join(','))
    .join('\n')
  const blob = new Blob([`\ufeff${header}\n${body}`], { type: 'text/csv;charset=utf-8' })
  const a = document.createElement('a')
  a.href = URL.createObjectURL(blob)
  a.download = `${config.value.title}-${new Date().toISOString().slice(0, 10)}.csv`
  a.click()
  URL.revokeObjectURL(a.href)
  toast(`已导出 ${filtered.value.length} 条记录`)
}

function reset() {
  keyword.value = ''
  statusFilter.value = ''
  page.value = 1
}

function switchPage(p) {
  page.value = Math.min(totalPages.value, Math.max(1, p))
}

const detailEntries = computed(() => {
  if (!current.value) return []
  return config.value.columns.map((c) => ({ label: c.label, value: current.value[c.key], type: c.type }))
})
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon :name="config.icon" :size="20" /></div>
      <div>
        <h1>{{ config.title }}</h1>
        <p>{{ config.desc }}</p>
      </div>
      <div class="page-actions">
        <a v-if="config.external" class="btn" :href="config.external" target="_blank">
          <Icon name="external-link" :size="14" />打开监控台
        </a>
        <button class="btn" @click="exportData"><Icon name="download" :size="14" />导出</button>
        <button v-if="!config.readonly" class="btn btn-primary" @click="openCreate">
          <Icon name="plus" :size="15" />{{ config.addText || '新建' }}
        </button>
      </div>
    </div>

    <div class="stat-strip">
      <div v-for="s in stats" :key="s.label" class="mini-stat">
        <span class="mini-icon" :class="s.tone"><Icon :name="s.icon" :size="17" /></span>
        <div>
          <div class="mini-value">{{ formatNumber(s.value) }}</div>
          <div class="mini-label">{{ s.label }}</div>
        </div>
      </div>
      <div class="strip-note">
        <Icon name="shield-check" :size="14" />
        <span>{{ config.readonly ? '当前模块为只读数据视图' : '数据实时来自数据库，保存后立即持久化' }}</span>
      </div>
    </div>

    <section class="card">
      <div class="toolbar">
        <div class="filters">
          <div class="search-input">
            <Icon name="search" :size="15" />
            <input v-model="keyword" class="input" placeholder="搜索关键字…" @input="page = 1" />
          </div>
          <select v-if="statusOptions.length" v-model="statusFilter" class="select" @change="page = 1">
            <option value="">全部状态</option>
            <option v-for="s in statusOptions" :key="s" :value="s">{{ s }}</option>
          </select>
          <button class="btn btn-ghost btn-sm" @click="reset"><Icon name="refresh" :size="13" />重置</button>
        </div>
        <div class="toolbar-right">
          <span class="muted text-xs">共 {{ filtered.length }} 条</span>
        </div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th v-for="c in config.columns" :key="c.key">{{ c.label }}</th>
              <th class="actions-col">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in paged" :key="row.id">
              <td v-for="c in config.columns" :key="c.key">
                <template v-if="c.type === 'main'">
                  <div class="cell-main">{{ row[c.key] }}</div>
                  <div v-if="c.sub" class="cell-sub">{{ row[c.sub] }}</div>
                </template>
                <template v-else-if="c.type === 'avatar'">
                  <div class="inline">
                    <span class="avatar avatar-sm">{{ String(row[c.key] || '?').slice(0, 1) }}</span>
                    <div>
                      <div class="cell-main">{{ row[c.key] }}</div>
                      <div v-if="c.sub" class="cell-sub">@{{ row[c.sub] }}</div>
                    </div>
                  </div>
                </template>
                <template v-else-if="c.type === 'badge'">
                  <span class="badge" :class="'badge-' + toneFor(row[c.key])">{{ row[c.key] }}</span>
                </template>
                <template v-else-if="c.type === 'number'">
                  <span class="strong">{{ formatNumber(row[c.key] ?? 0) }}</span>
                </template>
                <template v-else-if="c.type === 'progress'">
                  <div class="inline progress-cell">
                    <div class="progress"><span :style="{ width: Number(row[c.key] || 0) + '%', background: Number(row[c.key]) > 90 ? 'var(--success)' : Number(row[c.key]) > 50 ? 'var(--primary)' : 'var(--warning)' }"></span></div>
                    <span class="text-xs muted">{{ row[c.key] }}%</span>
                  </div>
                </template>
                <template v-else-if="c.type === 'mono'">
                  <span class="mono">{{ row[c.key] }}</span>
                </template>
                <template v-else>
                  <span>{{ row[c.key] }}</span>
                </template>
              </td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="查看详情" @click="openDetail(row)"><Icon name="eye" :size="15" /></button>
                  <button v-if="!config.readonly" class="icon-btn" title="编辑" @click="openEdit(row)"><Icon name="edit" :size="15" /></button>
                  <button v-if="!config.readonly" class="icon-btn danger-hover" title="删除" @click="askDelete(row)"><Icon name="trash" :size="15" /></button>
                </div>
              </td>
            </tr>
            <tr v-if="loading">
              <td :colspan="config.columns.length + 1">
                <div class="empty"><Icon name="refresh" :size="26" /><div>正在从数据库加载…</div></div>
              </td>
            </tr>
            <tr v-else-if="!paged.length">
              <td :colspan="config.columns.length + 1">
                <div class="empty"><Icon name="inbox" :size="26" /><div>没有找到匹配的记录</div></div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="pagination">
        <span>第 {{ page }} / {{ totalPages }} 页 · 每页 {{ pageSize }} 条</span>
        <div class="pages">
          <button class="page-btn" :disabled="page === 1" @click="switchPage(1)">首页</button>
          <button class="page-btn" :disabled="page === 1" @click="switchPage(page - 1)"><Icon name="chevron-left" :size="13" /></button>
          <button
            v-for="p in visiblePages"
            :key="p"
            class="page-btn"
            :class="{ active: p === page }"
            @click="switchPage(p)"
          >
            {{ p }}
          </button>
          <button class="page-btn" :disabled="page === totalPages" @click="switchPage(page + 1)"><Icon name="chevron-right" :size="13" /></button>
          <button class="page-btn" :disabled="page === totalPages" @click="switchPage(totalPages)">末页</button>
        </div>
      </div>
    </section>

    <!-- Create / edit -->
    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑' : '新建' }}{{ config.title.replace('管理', '') }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div v-for="f in config.fields" :key="f.key" class="field" :class="{ 'span-2': f.span === 2 || f.type === 'textarea' }">
              <label>{{ f.label }}<span v-if="f.required" class="required">*</span></label>
              <select v-if="f.type === 'select'" v-model="form[f.key]" class="select">
                <option v-for="o in f.options" :key="o" :value="o">{{ o }}</option>
              </select>
              <textarea v-else-if="f.type === 'textarea'" v-model="form[f.key]" class="textarea" :placeholder="f.placeholder"></textarea>
              <input v-else v-model="form[f.key]" class="input" :type="f.type === 'number' ? 'number' : 'text'" :placeholder="f.placeholder || `请输入${f.label}`" />
            </div>
          </div>
          <div class="hint-box" style="margin-top: 16px">
            <Icon name="alert-circle" :size="14" style="display: inline; vertical-align: -2px; margin-right: 4px" />
            保存后变更将写入数据库，刷新页面后仍然保留。
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" @click="save"><Icon name="save" :size="14" />保存</button>
        </div>
      </div>
    </div>

    <!-- Detail -->
    <div v-if="detailOpen" class="drawer-mask" @click.self="detailOpen = false">
      <div class="drawer">
        <div class="drawer-head">
          <div>
            <h3 style="font-size: 16px">记录详情</h3>
            <div class="text-xs muted" style="margin-top: 2px">ID · {{ current?.id }}</div>
          </div>
          <button class="icon-btn" style="margin-left: auto" @click="detailOpen = false"><Icon name="x" :size="18" /></button>
        </div>
        <div class="drawer-body">
          <div class="detail-list">
            <div v-for="(d, i) in detailEntries" :key="i" class="detail-row">
              <span class="detail-label">{{ d.label }}</span>
              <span class="detail-value">
                <span v-if="config.columns.find((c) => c.key === detailEntries[i].label.toLowerCase())"></span>
                {{ d.value ?? '—' }}
              </span>
            </div>
          </div>
          <div class="hint-box" style="margin-top: 18px">该视图为只读详情，编辑请返回列表操作。</div>
        </div>
      </div>
    </div>

    <!-- Delete confirm -->
    <div v-if="confirmTarget" class="modal-mask" @click.self="confirmTarget = null">
      <div class="modal" style="width: 420px">
        <div class="modal-body" style="padding-top: 24px">
          <div class="inline" style="align-items: flex-start; gap: 12px">
            <span class="confirm-icon"><Icon name="alert-circle" :size="20" /></span>
            <div>
              <div class="strong" style="font-size: 15px">确认删除该记录？</div>
              <div class="muted text-sm" style="margin-top: 4px">删除后将无法恢复，相关操作会记录到日志。</div>
            </div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="confirmTarget = null">取消</button>
          <button class="btn btn-danger" @click="doDelete">确认删除</button>
        </div>
      </div>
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
.stat-strip {
  display: flex;
  gap: 10px;
  margin-bottom: 14px;
  flex-wrap: wrap;
}
.mini-stat {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 168px;
  padding: 12px 16px;
  background: var(--card);
  border: 1px solid var(--border);
  border-radius: 10px;
}
.mini-icon {
  width: 34px;
  height: 34px;
  border-radius: 9px;
  display: grid;
  place-items: center;
}
.mini-icon.blue { background: var(--primary-soft); color: var(--primary); }
.mini-icon.green { background: var(--success-soft); color: var(--success); }
.mini-icon.orange { background: var(--warning-soft); color: var(--warning); }
.mini-value {
  font-size: 18px;
  font-weight: 650;
  line-height: 1.2;
  font-variant-numeric: tabular-nums;
}
.mini-label {
  font-size: 11.5px;
  color: var(--muted);
}
.strip-note {
  margin-left: auto;
  display: flex;
  align-items: center;
  gap: 6px;
  color: var(--muted);
  font-size: 11.5px;
  padding: 0 6px;
}
.actions-col {
  width: 110px;
  text-align: right !important;
}
.danger-hover:hover {
  color: var(--danger);
  background: var(--danger-soft);
}
.required {
  color: var(--danger);
  margin-left: 3px;
}
.progress-cell {
  min-width: 120px;
}
.progress-cell .progress {
  width: 70px;
}
.detail-list {
  border: 1px solid var(--border);
  border-radius: 9px;
  overflow: hidden;
}
.detail-row {
  display: flex;
  gap: 16px;
  padding: 11px 14px;
  border-bottom: 1px solid var(--border);
  font-size: 13px;
}
.detail-row:last-child {
  border-bottom: 0;
}
.detail-row:nth-child(odd) {
  background: var(--card-2);
}
.detail-label {
  width: 110px;
  color: var(--muted);
  flex-shrink: 0;
}
.detail-value {
  color: var(--text);
  word-break: break-all;
}
.confirm-icon {
  width: 40px;
  height: 40px;
  border-radius: 50%;
  background: var(--danger-soft);
  color: var(--danger);
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
</style>
