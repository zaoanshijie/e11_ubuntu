#!/bin/sh
# 【备用】把手动装的应用注册进应用中心。root 运行
#
# 关键坑：不同机器的 app 表结构不一样（有的有 appmeta_disabled / signature_trusted，
# 有的没有），照抄完整列清单会报 column does not exist。
# 所以这里用「复制一个已有应用的行再改字段」的写法，自动适配表结构。
#
# 另一个坑：复制行会带上 i18n_matadata，它优先级高于 name，
# 不改的话应用列表里会显示成被复制那个应用的名字（我们踩过，显示成 Mali GPU Driver）。
A=${APP_NAME:-trim.ai-runtime-rk3566}
APP=/var/apps/$A
VOLID=${DATA_VOL_ID:-1}
TEMPLATE=${TEMPLATE_APP:-mali-driver}

echo "=== 1. 表结构"
su postgres -c "psql -d appcenter -tAc \"SELECT count(*) FROM information_schema.columns WHERE table_name='app';\"" 2>/dev/null | sed 's/^/  列数: /'

echo
echo "=== 2. 复制模板行再改字段"
su postgres -c "psql -d appcenter" <<SQL 2>&1 | sed 's/^/  /'
BEGIN;
CREATE TEMP TABLE _ai_row AS SELECT * FROM app WHERE app_name='$TEMPLATE' LIMIT 1;
UPDATE _ai_row SET
  id = nextval('app_id_seq'),
  app_name = '$A',
  name = '飞牛AI引擎(RK356x)',
  version = '1.0.1',
  path = '$APP',
  status = 'running',
  manual_install = true,
  is_stop = false,
  is_uninstall = false,
  source = 'official',
  source_id = NULL,
  disable_authorization_path = true,
  install_volume_id = $VOLID,
  data_volume_id = $VOLID,
  platform = 'arm',
  created_at = now(),
  updated_at = now();
INSERT INTO app SELECT * FROM _ai_row;
COMMIT;
SQL

echo
echo "=== 3. 修显示名（i18n_matadata 会覆盖 name）"
su postgres -c "psql -d appcenter" <<'SQL' 2>&1 | sed 's/^/  /'
UPDATE app SET
  i18n_matadata = '{"zh-CN":{"Maintainer":"飞牛","Distributor":"飞牛","MaintainerUrl":"https://www.fnnas.com","DistributorUrl":"https://www.fnnas.com","Desc":"在 RK3566/RK3568 芯片设备上运行飞牛 AI 所需的模型和环境，安装后，可在相册等应用中启用 NPU 加速。","ChangeLog":"","DisplayName":"飞牛AI引擎(RK356x)","BackupGuide":""}}',
  tags = 'Drive',
  maintainer = '飞牛',
  distributor = '飞牛'
WHERE app_name = 'trim.ai-runtime-rk3566';
SQL

echo
echo "=== 4. 结果"
su postgres -c "psql -d appcenter -c \"SELECT id, app_name, version, status FROM app WHERE app_name LIKE '%ai-runtime%';\"" 2>&1 | sed 's/^/  /'
appcenter-cli list 2>&1 | sed 's/^/  /'
echo "  status: $(appcenter-cli status $A 2>/dev/null)"
echo "  check:  $(appcenter-cli check $A 2>/dev/null)"
