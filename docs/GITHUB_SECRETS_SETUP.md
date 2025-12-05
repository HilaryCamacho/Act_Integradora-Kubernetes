# 🔐 Configuración de Secretos en GitHub

## Universidad Tecmilenio - Actividad Integradora

Guía para configurar los secretos necesarios en GitHub para el pipeline de CI/CD.

---

## 📋 Secretos Requeridos

| Secreto | Requerido | Descripción |
|---------|-----------|-------------|
| `AWS_ACCESS_KEY_ID` | ✅ Sí | ID de clave de acceso de AWS |
| `AWS_SECRET_ACCESS_KEY` | ✅ Sí | Clave secreta de acceso de AWS |
| `AWS_SESSION_TOKEN` | ⚠️ Solo AWS Academy | Token de sesión temporal |

---

## 🚶 Paso a Paso

### 1. Ir a Configuración del Repositorio

1. Navega a tu repositorio en GitHub
2. Click en **Settings** (⚙️ Configuración)
3. En el menú lateral, click en **Secrets and variables**
4. Click en **Actions**

### 2. Agregar Nuevos Secretos

Click en **New repository secret** para cada secreto:

#### Secreto 1: AWS_ACCESS_KEY_ID

- **Name:** `AWS_ACCESS_KEY_ID`
- **Secret:** Tu access key ID de AWS
- Click **Add secret**

#### Secreto 2: AWS_SECRET_ACCESS_KEY

- **Name:** `AWS_SECRET_ACCESS_KEY`
- **Secret:** Tu secret access key de AWS
- Click **Add secret**

#### Secreto 3: AWS_SESSION_TOKEN (Solo para AWS Academy)

- **Name:** `AWS_SESSION_TOKEN`
- **Secret:** Tu session token de AWS Academy
- Click **Add secret**

---

## 🎓 Para Usuarios de AWS Academy

### Obtener Credenciales

1. Ingresa a **AWS Academy Learner Lab**
2. Click en **Start Lab** si no está iniciado
3. Click en **AWS Details** (lado derecho)
4. Click en **Show** junto a "AWS CLI"
5. Verás algo como:

```
[default]
aws_access_key_id=ASIA...
aws_secret_access_key=abc123...
aws_session_token=FwoGZXIvY...
```

6. Copia cada valor a su respectivo secreto en GitHub

### ⚠️ Importante para AWS Academy

- Las credenciales **expiran cada 4 horas**
- Debes **actualizar los secretos** cada vez que inicies una nueva sesión
- El lab se puede extender haciendo click en **Start Lab** nuevamente

---

## 🔄 Actualizar Secretos

Cuando necesites actualizar un secreto:

1. Ve a **Settings** → **Secrets and variables** → **Actions**
2. Encuentra el secreto a actualizar
3. Click en **Update** (ícono de lápiz)
4. Ingresa el nuevo valor
5. Click **Update secret**

---

## ✅ Verificar Configuración

### Verificar en GitHub

Después de agregar todos los secretos, deberías ver:

```
Repository secrets
├── AWS_ACCESS_KEY_ID          Updated just now
├── AWS_SECRET_ACCESS_KEY      Updated just now
└── AWS_SESSION_TOKEN          Updated just now  (opcional)
```

### Verificar en el Workflow

El workflow usará los secretos así:

```yaml
- name: Configure AWS Credentials
  uses: aws-actions/configure-aws-credentials@v4
  with:
    aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
    aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
    aws-session-token: ${{ secrets.AWS_SESSION_TOKEN }}
    aws-region: us-east-1
```

---

## 🔒 Seguridad

### Mejores Prácticas

1. **Nunca** compartas tus credenciales de AWS
2. **Nunca** commits credenciales en el código
3. Los secretos de GitHub están **encriptados**
4. Los secretos **no se muestran** en los logs

### ¿Qué pasa si comprometo mis credenciales?

1. Ve a la consola de AWS
2. IAM → Users → Tu usuario
3. Security credentials → Access keys
4. **Delete** la clave comprometida
5. **Create new access key**
6. Actualiza los secretos en GitHub

---

## 🧪 Probar la Configuración

### Trigger Manual del Workflow

1. Ve a **Actions** en tu repositorio
2. Selecciona el workflow **CD Pipeline - Deploy to AWS**
3. Click en **Run workflow**
4. Selecciona la rama y click **Run workflow**

### Verificar Logs

1. Click en la ejecución del workflow
2. Verifica el paso **Configurar credenciales AWS**
3. Si ves ✅, las credenciales funcionan

---

## 🐛 Troubleshooting

### Error: "Unable to locate credentials"

**Causa:** Los secretos no están configurados correctamente.

**Solución:**
1. Verifica que los nombres de los secretos sean exactos
2. Verifica que los valores no tengan espacios extra
3. Para AWS Academy, asegúrate que el lab esté activo

### Error: "The security token included in the request is expired"

**Causa:** Token de sesión expirado (AWS Academy).

**Solución:**
1. Ve a AWS Academy
2. Click **Start Lab** para reiniciar
3. Obtén nuevas credenciales
4. Actualiza los 3 secretos en GitHub

### Error: "Access Denied"

**Causa:** El usuario no tiene permisos suficientes.

**Solución:**
1. Verifica que tu usuario IAM tenga los permisos necesarios
2. Para AWS Academy, usa las credenciales del Learner Lab (tienen permisos completos)

---

## 📚 Referencias

- [GitHub Docs - Encrypted Secrets](https://docs.github.com/en/actions/security-guides/encrypted-secrets)
- [AWS Configure Credentials Action](https://github.com/aws-actions/configure-aws-credentials)

