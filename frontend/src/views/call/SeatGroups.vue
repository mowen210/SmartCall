<script setup>
import { onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('groups')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '坐席组加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const modalOpen = ref(false)
const editing = ref(null)
const form = reactive({ name: '', leader: '', members: 1, strategy: '轮询', maxWait: 60 })

function tone(s) {
  return s === '启用' ? 'success' : 'neutral'
}

function openCreate() {
  editing.value = null
  Object.assign(form, { name: '', leader: '', members: 1, strategy: '轮询', maxWait: 60 })
  modalOpen.value = true
}

function openEdit(row) {
  editing.value = row
  Object.assign(form, row)
  modalOpen.value = true
}

async function save() {
  if (!form.name) {
    toast('请填写坐席组名称', 'error')
    return
  }
  try {
    if (editing.value) {
      await api.callUpdate('groups', editing.value.id, { ...form })
    } else {
      await api.callCreate('groups', { ...form, status: '启用' })
    }
    modalOpen.value = false
    toast('坐席组已保存')
    await load()
  } catch (error) {
    toast(error.message || '坐席组保存失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="users" :size="20" /></div>
      <div>
        <h1>坐席组</h1>
        <p>按技能与业务划分坐席组，配置分配策略、最大排队时长与成员。</p>
      </div>
      <div class="page-actions">
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="15" />新建坐席组</button>
      </div>
    </div>

    <div class="grid-3" style="margin-bottom: 14px">
      <div class="card mini">
        <span class="mini-ico blue"><Icon name="layers" :size="18" /></span>
        <div><div class="mini-val">{{ rows.length }}</div><div class="mini-label">坐席组</div></div>
      </div>
      <div class="card mini">
        <span class="mini-ico green"><Icon name="users" :size="18" /></span>
        <div><div class="mini-val">{{ rows.reduce((s, g) => s + Number(g.members || 0), 0) }}</div><div class="mini-label">坐席成员</div></div>
      </div>
      <div class="card mini">
        <span class="mini-ico orange"><Icon name="gauge" :size="18" /></span>
        <div><div class="mini-val">{{ rows.length ? Math.round(rows.reduce((s, g) => s + Number(g.answerRate || 0), 0) / rows.length) + '%' : '0%' }}</div><div class="mini-label">平均接通率</div></div>
      </div>
    </div>

    <section class="card">
      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr><th>坐席组</th><th>组长</th><th>成员</th><th>分配策略</th><th>最大排队</th><th>今日来电</th><th>接通率</th><th>状态</th><th style="text-align: right">操作</th></tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="9" class="text-xs muted">正在从数据库加载坐席组…</td>
            </tr>
            <tr v-for="g in rows" :key="g.id">
              <td><div class="cell-main">{{ g.name }}</div><div class="cell-sub">ACD 队列 {{ String(g.id).padStart(3, '0') }}</div></td>
              <td>{{ g.leader }}</td>
              <td><span class="strong">{{ g.members }}</span> 人</td>
              <td><span class="badge badge-info">{{ g.strategy }}</span></td>
              <td>{{ g.maxWait }}s</td>
              <td>{{ g.todayCalls }}</td>
              <td>
                <div class="inline">
                  <div class="progress" style="width: 70px"><span :style="{ width: g.answerRate + '%', background: g.answerRate > 95 ? 'var(--success)' : 'var(--primary)' }"></span></div>
                  <span class="text-xs muted">{{ g.answerRate }}%</span>
                </div>
              </td>
              <td><span class="badge" :class="'badge-' + tone(g.status)">{{ g.status }}</span></td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="编辑" @click="openEdit(g)"><Icon name="edit" :size="15" /></button>
                  <button class="icon-btn" title="成员" @click="toast(`正在查看 ${g.name} 成员`)"><Icon name="users" :size="15" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑坐席组' : '新建坐席组' }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field"><label>坐席组名称<span class="req">*</span></label><input v-model="form.name" class="input" /></div>
            <div class="field"><label>组长</label><input v-model="form.leader" class="input" /></div>
            <div class="field"><label>分配策略</label><select v-model="form.strategy" class="select"><option>轮询</option><option>最少接听</option><option>技能优先</option><option>固定分配</option></select></div>
            <div class="field"><label>最大排队时长（秒）</label><input v-model.number="form.maxWait" type="number" class="input" /></div>
            <div class="field span-2"><label>组内成员</label><textarea class="textarea" placeholder="从坐席列表选择成员…"></textarea></div>
          </div>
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
.mini { display: flex; align-items: center; gap: 12px; padding: 14px 18px; }
.mini-ico { width: 36px; height: 36px; border-radius: 9px; display: grid; place-items: center; }
.mini-ico.blue { background: var(--primary-soft); color: var(--primary); }
.mini-ico.green { background: var(--success-soft); color: var(--success); }
.mini-ico.orange { background: var(--warning-soft); color: var(--warning); }
.mini-val { font-size: 20px; font-weight: 650; line-height: 1.2; }
.mini-label { font-size: 11.5px; color: var(--muted); }
.req { color: var(--danger); margin-left: 3px; }
</style>
