<script setup>
import { computed, onMounted, onUnmounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast, formatNumber } from '@/store'

const route = useRoute()
const rows = ref([])
const total = ref(0)
const page = ref(1)
const pageSize = 10
const loading = ref(false)
const keyword = ref('')
const status = ref('')
const priority = ref('')
const stats = ref({ total: 0, pending: 0, processing: 0, resolved: 0 })
const detail = ref(null)
const createOpen = ref(false)
const saving = ref(false)
const form = reactive({ title: '', phone: '', type: '咨询', priority: '普通', description: '', assigneeId: '', assignee: '未分配' })
const users = ref([])
const assignOpen = ref(false)
const assignTarget = ref(null)
const assignForm = reactive({ assigneeId: '', assignee: '' })
const assignSaving = ref(false)
const completeOpen = ref(false)
const completeTarget = ref(null)
const completeForm = reactive({ note: '', attachments: [] })
const completeFiles = ref([])
const completeSaving = ref(false)
let searchTimer = null

const totalPages = computed(() => Math.max(1, Math.ceil(total.value / pageSize)))
const statCards = computed(() => [
  { label: '工单总数', value: formatNumber(stats.value.total || 0), note: '当前租户', icon: 'file-text', tone: 'blue' },
  { label: '待处理', value: formatNumber(stats.value.pending || 0), note: '需要跟进', icon: 'clock', tone: 'orange' },
  { label: '处理中', value: formatNumber(stats.value.processing || 0), note: '正在解决', icon: 'headphones', tone: 'purple' },
  { label: '已完成', value: formatNumber(stats.value.resolved || 0), note: '完成闭环', icon: 'check-circle', tone: 'green' },
])

async function load() {
  loading.value = true
  try {
    const data = await api.tickets({
      pageNum: page.value,
      pageSize,
      keyword: keyword.value.trim(),
      status: status.value,
      priority: priority.value,
    })
    rows.value = data.list || []
    total.value = Number(data.total || 0)
    stats.value = data.stats || stats.value
  } catch (e) {
    rows.value = []
    total.value = 0
    toast(e?.message || '工单加载失败', 'error')
  } finally {
    loading.value = false
  }
}

async function loadUsers() {
  try {
    const data = await api.users({ pageNum: 1, pageSize: 200 })
    users.value = (data?.list || []).map((u) => ({
      id: String(u.id),
      name: u.nickName || u.userName || u.loginId || `用户${u.id}`,
      loginId: u.loginId || '',
    }))
  } catch (e) {
    users.value = []
  }
}

function userLabel(user) {
  return user.loginId && user.loginId !== user.name ? `${user.name} · ${user.loginId}` : user.name
}

function selectedUserName(id) {
  return users.value.find((u) => u.id === String(id))?.name || ''
}

watch([status, priority], () => {
  if (page.value === 1) load()
  else page.value = 1
})
watch(page, load)
watch(keyword, () => {
  clearTimeout(searchTimer)
  searchTimer = setTimeout(() => {
    if (page.value === 1) load()
    else page.value = 1
  }, 300)
})

onMounted(() => {
  if (route.query.keyword) keyword.value = String(route.query.keyword)
  loadUsers()
  load()
})
onUnmounted(() => clearTimeout(searchTimer))

function go(target) {
  page.value = Math.max(1, Math.min(totalPages.value, target))
}

function statusTone(value) {
  if (value === '已完成' || value === '已解决') return 'success'
  if (value === '已关闭') return 'neutral'
  if (value === '处理中') return 'primary'
  return 'warning'
}

function priorityTone(value) {
  if (value === '紧急') return 'danger'
  if (value === '低') return 'neutral'
  return 'warning'
}

function fmtTime(value) {
  return value ? String(value).slice(5, 16) : '—'
}

function fmtSize(size) {
  const bytes = Number(size || 0)
  if (!bytes) return '—'
  if (bytes < 1024) return `${bytes} B`
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`
  return `${(bytes / 1024 / 1024).toFixed(1)} MB`
}

function isFinished(value) {
  return value === '已完成' || value === '已解决' || value === '已关闭'
}

async function openDetail(row) {
  try {
    detail.value = await api.ticketDetail(row.id)
  } catch (e) {
    toast(e?.message || '工单详情加载失败', 'error')
  }
}

async function updateStatus(row, next) {
  try {
    const updated = await api.ticketUpdate(row.id, { status: next })
    toast(`工单 ${row.ticketNo} 已更新为“${next}”`)
    if (detail.value?.id === row.id) detail.value = updated
    await load()
  } catch (e) {
    toast(e?.message || '工单状态更新失败', 'error')
  }
}

function openAssign(row) {
  if (!row) return
  assignTarget.value = row
  assignForm.assigneeId = row.assigneeId ? String(row.assigneeId) : ''
  assignForm.assignee = row.assignee && row.assignee !== '未分配' ? row.assignee : ''
  assignOpen.value = true
}

async function saveAssign() {
  if (!assignTarget.value) return
  if (!assignForm.assigneeId) {
    toast('请选择处理人', 'error')
    return
  }
  const name = selectedUserName(assignForm.assigneeId)
  assignSaving.value = true
  try {
    const updated = await api.ticketUpdate(assignTarget.value.id, {
      assigneeId: assignForm.assigneeId,
      assignee: name || '未分配',
    })
    toast(`工单已指派给 ${name || '处理人'}`)
    assignOpen.value = false
    if (detail.value?.id === updated.id) detail.value = updated
    await load()
  } catch (e) {
    toast(e?.message || '工单指派失败', 'error')
  } finally {
    assignSaving.value = false
  }
}

function openComplete(row) {
  if (!row) return
  const source = detail.value?.id === row.id ? detail.value : row
  completeTarget.value = row
  completeForm.note = source.completionNote || ''
  completeForm.attachments = Array.isArray(source.attachments) ? source.attachments.map((a) => ({ ...a })) : []
  completeFiles.value = []
  completeOpen.value = true
}

function onCompleteFiles(event) {
  completeFiles.value.push(...Array.from(event.target.files || []))
  event.target.value = ''
}

function removePendingFile(index) {
  completeFiles.value.splice(index, 1)
}

function removeAttachment(index) {
  completeForm.attachments.splice(index, 1)
}

async function downloadAttachment(att) {
  if (!att?.fileId) return
  try {
    const blob = await api.recordingBlob(att.fileId)
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = att.fileName || '工单附件'
    a.click()
    setTimeout(() => URL.revokeObjectURL(url), 1000)
  } catch (e) {
    toast(e?.message || '附件下载失败', 'error')
  }
}

async function saveComplete() {
  if (!completeTarget.value) return
  completeSaving.value = true
  try {
    const uploaded = []
    for (const file of completeFiles.value) {
      const fileId = await api.uploadFile(file)
      uploaded.push({ fileId: String(fileId), fileName: file.name, fileSize: file.size })
    }
    const updated = await api.ticketUpdate(completeTarget.value.id, {
      status: '已完成',
      completionNote: completeForm.note.trim(),
      attachments: [...completeForm.attachments, ...uploaded],
    })
    toast(`工单 ${updated.ticketNo} 已完成`)
    completeOpen.value = false
    if (detail.value?.id === updated.id) detail.value = updated
    await load()
  } catch (e) {
    toast(e?.message || '工单完成失败', 'error')
  } finally {
    completeSaving.value = false
  }
}

function openCreate() {
  Object.assign(form, { title: '', phone: '', type: '咨询', priority: '普通', description: '', assigneeId: '', assignee: '未分配' })
  createOpen.value = true
}

async function saveTicket() {
  if (!form.title.trim()) {
    toast('请填写工单标题', 'error')
    return
  }
  saving.value = true
  try {
    const assignee = selectedUserName(form.assigneeId) || '未分配'
    const created = await api.ticketCreate({ ...form, assignee })
    createOpen.value = false
    toast(`工单已创建：${created.ticketNo}`)
    await load()
    detail.value = created
  } catch (e) {
    toast(e?.message || '工单创建失败', 'error')
  } finally {
    saving.value = false
  }
}

function closeDetail() {
  detail.value = null
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="file-text" :size="20" /></div>
      <div>
        <h1>工单管理</h1>
        <p>查看、指派 AI 通话自动生成的工单，跟踪处理过程并完成闭环。</p>
      </div>
      <div class="page-actions">
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="14" />新建工单</button>
      </div>
    </div>

    <div class="stat-row">
      <div v-for="s in statCards" :key="s.label" class="card stat-card">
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
            <input v-model="keyword" class="input" placeholder="搜索工单号 / 手机号 / 标题" @input="page = 1" />
          </div>
          <select v-model="status" class="select">
            <option value="">全部状态</option>
            <option>待处理</option>
            <option>处理中</option>
            <option>已完成</option>
            <option>已关闭</option>
          </select>
          <select v-model="priority" class="select">
            <option value="">全部优先级</option>
            <option>紧急</option>
            <option>普通</option>
            <option>低</option>
          </select>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ total }} 条</span></div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th>工单号 / 标题</th>
              <th>客户号码</th>
              <th>类型</th>
              <th>优先级</th>
              <th>状态</th>
              <th>处理人</th>
              <th>创建时间</th>
              <th style="text-align: right">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in rows" :key="row.id">
              <td>
                <div class="mono strong">{{ row.ticketNo }}</div>
                <div class="cell-sub ticket-title">{{ row.title }}</div>
              </td>
              <td class="mono">{{ row.phone || '—' }}</td>
              <td><span class="badge badge-neutral">{{ row.type }}</span></td>
              <td><span class="badge" :class="'badge-' + priorityTone(row.priority)">{{ row.priority }}</span></td>
              <td><span class="badge" :class="'badge-' + statusTone(row.status)">{{ row.status }}</span></td>
              <td class="text-sm">{{ row.assignee || '未分配' }}</td>
              <td class="text-xs muted">{{ fmtTime(row.createTime) }}</td>
              <td>
                <div class="table-actions">
                  <button class="btn btn-sm btn-ghost" @click="openDetail(row)">查看</button>
                  <button class="btn btn-sm" @click="openAssign(row)">指派</button>
                  <button v-if="row.status === '待处理'" class="btn btn-sm" @click="updateStatus(row, '处理中')">开始处理</button>
                  <button v-if="!isFinished(row.status)" class="btn btn-sm btn-primary" @click="openComplete(row)">完成</button>
                </div>
              </td>
            </tr>
            <tr v-if="!rows.length">
              <td colspan="8"><div class="empty"><Icon name="inbox" :size="26" />{{ loading ? '正在加载…' : '暂无工单，去通话记录创建一个吧' }}</div></td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="pagination">
        <span>第 {{ page }} / {{ totalPages }} 页</span>
        <div class="pages">
          <button class="page-btn" :disabled="page === 1" @click="go(page - 1)"><Icon name="chevron-left" :size="13" /></button>
          <button v-for="p in totalPages" :key="p" class="page-btn" :class="{ active: p === page }" @click="go(p)">{{ p }}</button>
          <button class="page-btn" :disabled="page === totalPages" @click="go(page + 1)"><Icon name="chevron-right" :size="13" /></button>
        </div>
      </div>
    </section>

    <div v-if="detail" class="drawer-mask" @click.self="closeDetail">
      <div class="drawer">
        <div class="drawer-head">
          <div>
            <h3 style="font-size: 16px">{{ detail.title }}</h3>
            <div class="text-xs muted" style="margin-top: 2px">{{ detail.ticketNo }} · {{ detail.createTime }}</div>
          </div>
          <span class="badge" :class="'badge-' + statusTone(detail.status)" style="margin-left: 12px">{{ detail.status }}</span>
          <button class="btn btn-sm" style="margin-left: 10px" @click="openAssign(detail)">指派处理人</button>
          <button class="icon-btn" style="margin-left: auto" @click="closeDetail"><Icon name="x" :size="18" /></button>
        </div>
        <div class="drawer-body">
          <div class="detail-grid">
            <div><span>客户号码</span><strong>{{ detail.phone || '—' }}</strong></div>
            <div><span>工单类型</span><strong>{{ detail.type }}</strong></div>
            <div><span>优先级</span><strong :class="'priority-' + priorityTone(detail.priority)">{{ detail.priority }}</strong></div>
            <div><span>处理人</span><strong>{{ detail.assignee || '未分配' }}</strong></div>
            <div><span>来源</span><strong>{{ detail.source || '—' }}</strong></div>
            <div><span>更新时间</span><strong>{{ detail.updateTime || '—' }}</strong></div>
            <div><span>完成时间</span><strong>{{ detail.completedAt || '—' }}</strong></div>
          </div>

          <div class="section-label">问题描述</div>
          <div class="desc-box">{{ detail.description || '暂无补充描述' }}</div>

          <template v-if="detail.completionNote || (detail.attachments || []).length">
            <div class="section-label">处理结果</div>
            <div class="desc-box">{{ detail.completionNote || '无备注' }}</div>
            <div v-if="(detail.attachments || []).length" class="attachment-list">
              <div v-for="(att, index) in detail.attachments" :key="att.fileId || index" class="attachment-item">
                <Icon name="file" :size="15" />
                <span class="attachment-name">{{ att.fileName || '附件' }}</span>
                <span class="attachment-size">{{ fmtSize(att.fileSize) }}</span>
                <button class="icon-btn" title="下载附件" @click="downloadAttachment(att)"><Icon name="download" :size="14" /></button>
              </div>
            </div>
          </template>

          <template v-if="detail.callId">
            <div class="section-label">关联通话</div>
            <div class="call-box">
              <div>
                <span>通话时间</span>
                <strong>{{ detail.callTime || '—' }}</strong>
              </div>
              <div>
                <span>通话时长</span>
                <strong>{{ detail.callDuration || '00:00' }}</strong>
              </div>
              <div>
                <span>接待方式</span>
                <strong>{{ detail.callType || '—' }}</strong>
              </div>
              <div>
                <span>智能体</span>
                <strong>{{ detail.agentName || '—' }}</strong>
              </div>
            </div>
          </template>

          <template v-if="(detail.transcript || []).length">
            <div class="section-label">对话转写</div>
            <div class="transcript">
              <div v-for="(item, index) in detail.transcript" :key="index" class="bubble-row" :class="item.role">
                <span class="bubble-avatar">{{ item.role === 'ai' ? 'AI' : item.role === 'transferTalk' ? '人' : item.role === 'transfer' ? '转' : '客' }}</span>
                <div class="bubble">
                  <div class="bubble-text">{{ item.text }}</div>
                  <div class="bubble-time">{{ item.time }}</div>
                </div>
              </div>
            </div>
          </template>
        </div>
        <div class="drawer-foot">
          <button v-if="detail.status === '待处理'" class="btn" @click="updateStatus(detail, '处理中')">开始处理</button>
          <button class="btn" @click="openAssign(detail)">指派处理人</button>
          <button v-if="!isFinished(detail.status)" class="btn btn-primary" @click="openComplete(detail)">完成工单</button>
          <button class="btn" style="margin-left: auto" @click="closeDetail">关闭</button>
        </div>
      </div>
    </div>

    <div v-if="createOpen" class="modal-mask" @click.self="createOpen = false">
      <div class="modal">
        <div class="modal-head">
          <div>
            <h3>新建工单</h3>
            <div class="text-xs muted" style="margin-top: 2px">手工登记客户问题，保存后可随时查看进度</div>
          </div>
          <button class="icon-btn" style="margin-left: auto" @click="createOpen = false"><Icon name="x" :size="18" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field span-2">
              <label>工单标题<span class="req">*</span></label>
              <input v-model="form.title" class="input" placeholder="简要描述客户问题" />
            </div>
            <div class="field"><label>客户号码</label><input v-model="form.phone" class="input" placeholder="手机号或分机号" /></div>
            <div class="field">
              <label>工单类型</label>
              <select v-model="form.type" class="select"><option>咨询</option><option>投诉</option><option>建议</option><option>故障</option><option>其他</option></select>
            </div>
            <div class="field">
              <label>优先级</label>
              <select v-model="form.priority" class="select"><option>普通</option><option>紧急</option><option>低</option></select>
            </div>
            <div class="field"><label>处理人</label>
              <select v-model="form.assigneeId" class="select">
                <option value="">未分配</option>
                <option v-for="u in users" :key="u.id" :value="u.id">{{ userLabel(u) }}</option>
              </select>
            </div>
            <div class="field span-2">
              <label>问题描述</label>
              <textarea v-model="form.description" class="textarea" placeholder="补充客户诉求、已尝试的处理方式等"></textarea>
            </div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="createOpen = false">取消</button>
          <button class="btn btn-primary" :disabled="saving" @click="saveTicket">{{ saving ? '创建中…' : '确认创建' }}</button>
        </div>
      </div>
    </div>

    <div v-if="assignOpen" class="modal-mask" @click.self="assignOpen = false">
      <div class="modal" style="width: 500px">
        <div class="modal-head">
          <div>
            <h3>指派处理人</h3>
            <div class="text-xs muted" style="margin-top: 2px">{{ assignTarget?.ticketNo }} · {{ assignTarget?.title }}</div>
          </div>
          <button class="icon-btn" style="margin-left: auto" @click="assignOpen = false"><Icon name="x" :size="18" /></button>
        </div>
        <div class="modal-body">
          <div class="assign-summary">
            <span>当前处理人</span>
            <strong>{{ assignTarget?.assignee || '未分配' }}</strong>
          </div>
          <div class="field" style="margin-top: 14px">
            <label>选择处理人</label>
            <select v-model="assignForm.assigneeId" class="select">
              <option value="">请选择处理人</option>
              <option v-for="u in users" :key="u.id" :value="u.id">{{ userLabel(u) }}</option>
            </select>
            <span class="field-note">指派后处理人可在工单详情中查看并继续处理。</span>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="assignOpen = false">取消</button>
          <button class="btn btn-primary" :disabled="assignSaving" @click="saveAssign">{{ assignSaving ? '指派中…' : '确认指派' }}</button>
        </div>
      </div>
    </div>

    <div v-if="completeOpen" class="modal-mask" @click.self="completeOpen = false">
      <div class="modal" style="width: 640px">
        <div class="modal-head">
          <div>
            <h3>完成工单</h3>
            <div class="text-xs muted" style="margin-top: 2px">{{ completeTarget?.ticketNo }} · {{ completeTarget?.title }}</div>
          </div>
          <button class="icon-btn" style="margin-left: auto" @click="completeOpen = false"><Icon name="x" :size="18" /></button>
        </div>
        <div class="modal-body">
          <div class="field">
            <label>处理备注</label>
            <textarea v-model="completeForm.note" class="textarea" rows="4" placeholder="填写处理过程、处理结果或客户反馈，可留空。"></textarea>
          </div>
          <div class="field" style="margin-top: 14px">
            <label>附件信息</label>
            <div class="attachment-upload">
              <label class="btn btn-sm upload-btn">
                <Icon name="upload" :size="14" />添加附件
                <input type="file" multiple hidden @change="onCompleteFiles" />
              </label>
              <span class="text-xs muted">支持图片、PDF、Word、Excel 等文件</span>
            </div>
            <div v-if="completeForm.attachments.length || completeFiles.length" class="attachment-list">
              <div v-for="(att, index) in completeForm.attachments" :key="'old-' + (att.fileId || index)" class="attachment-item">
                <Icon name="file" :size="15" />
                <span class="attachment-name">{{ att.fileName || '附件' }}</span>
                <span class="attachment-size">{{ fmtSize(att.fileSize) }}</span>
                <button class="icon-btn" title="移除附件" @click="removeAttachment(index)"><Icon name="x" :size="14" /></button>
              </div>
              <div v-for="(file, index) in completeFiles" :key="'new-' + index" class="attachment-item">
                <Icon name="file" :size="15" />
                <span class="attachment-name">{{ file.name }}</span>
                <span class="attachment-size">{{ fmtSize(file.size) }}</span>
                <button class="icon-btn" title="移除附件" @click="removePendingFile(index)"><Icon name="x" :size="14" /></button>
              </div>
            </div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="completeOpen = false">取消</button>
          <button class="btn btn-primary" :disabled="completeSaving" @click="saveComplete">{{ completeSaving ? '提交中…' : '确认完成' }}</button>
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
.stat-row {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 14px;
  margin-bottom: 14px;
}
.stat-card {
  display: flex;
  gap: 12px;
  padding: 15px 18px;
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
.stat-value {
  font-size: 21px;
  font-weight: 650;
  line-height: 1.2;
  font-variant-numeric: tabular-nums;
}
.stat-label { font-size: 12px; color: var(--text-2); margin-top: 1px; }
.stat-note { font-size: 10.5px; color: var(--subtle); margin-top: 2px; }
.ticket-title {
  max-width: 250px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.detail-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 10px;
}
.detail-grid div {
  background: var(--card-2);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 9px 11px;
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.detail-grid span { font-size: 10.5px; color: var(--muted); }
.detail-grid strong { font-size: 12.5px; font-weight: 500; }
.assign-summary {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 10px 12px;
  border: 1px solid var(--border);
  border-radius: 8px;
  background: var(--card-2);
  font-size: 12px;
}
.assign-summary span { color: var(--muted); }
.assign-summary strong { font-size: 12.5px; font-weight: 600; }
.field-note { display: block; color: var(--subtle); font-size: 11px; }
.attachment-upload { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.upload-btn { cursor: pointer; }
.attachment-list { display: flex; flex-direction: column; gap: 7px; margin-top: 9px; }
.attachment-item {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
  padding: 8px 10px;
  border: 1px solid var(--border);
  border-radius: 7px;
  background: var(--card-2);
  color: var(--text-2);
}
.attachment-name { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 12px; }
.attachment-size { flex-shrink: 0; color: var(--subtle); font-size: 11px; }
.table-actions { flex-wrap: wrap; justify-content: flex-end; }
.priority-danger { color: var(--danger); }
.priority-warning { color: var(--warning); }
.priority-neutral { color: var(--muted); }
.section-label {
  font-size: 11.5px;
  font-weight: 600;
  color: var(--muted);
  margin: 18px 0 8px;
  letter-spacing: 0.4px;
}
.desc-box {
  padding: 12px 13px;
  border: 1px solid var(--border);
  border-radius: 9px;
  background: var(--card-2);
  color: var(--text-2);
  font-size: 12.5px;
  line-height: 1.7;
  white-space: pre-wrap;
}
.call-box {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 9px;
  padding: 11px 12px;
  border: 1px solid var(--primary-soft);
  border-radius: 9px;
  background: var(--primary-soft-2);
}
.call-box div { display: flex; flex-direction: column; gap: 2px; }
.call-box span { font-size: 10.5px; color: var(--muted); }
.call-box strong { font-size: 12px; font-weight: 500; }
.transcript { display: flex; flex-direction: column; gap: 12px; }
.bubble-row { display: flex; gap: 8px; align-items: flex-start; }
.bubble-row.user { flex-direction: row-reverse; }
.bubble-avatar {
  width: 26px;
  height: 26px;
  border-radius: 7px;
  background: var(--primary-soft);
  color: var(--primary);
  display: grid;
  place-items: center;
  font-size: 10px;
  font-weight: 600;
  flex-shrink: 0;
}
.bubble-row.user .bubble-avatar { background: var(--purple-soft); color: var(--purple); }
.bubble-row.transfer .bubble-avatar { background: var(--warning-soft); color: var(--warning); }
.bubble-row.transferTalk .bubble-avatar { background: var(--primary-soft); color: var(--primary); }
.bubble {
  max-width: 82%;
  background: var(--card-2);
  border: 1px solid var(--border);
  border-radius: 4px 10px 10px 10px;
  padding: 8px 11px;
}
.bubble-row.user .bubble {
  background: var(--primary-soft);
  border-color: transparent;
  border-radius: 10px 4px 10px 10px;
}
.bubble-row.transfer .bubble {
  background: var(--warning-soft);
  border-color: transparent;
}
.bubble-row.transferTalk .bubble {
  background: var(--primary-soft);
  border-color: transparent;
}
.bubble-text { font-size: 12.5px; line-height: 1.65; color: var(--text-2); }
.bubble-time { font-size: 10px; color: var(--subtle); margin-top: 3px; }
@media (max-width: 1000px) {
  .stat-row { grid-template-columns: 1fr 1fr; }
  .detail-grid { grid-template-columns: 1fr 1fr; }
}
@media (max-width: 700px) {
  .detail-grid, .call-box { grid-template-columns: 1fr; }
  .attachment-upload { align-items: flex-start; flex-direction: column; }
  .table-actions { justify-content: flex-start; }
}
</style>
