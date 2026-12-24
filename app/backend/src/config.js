function required(name) {
  const value = process.env[name];
  if (!value) {
    throw new Error(`Missing environment variable: ${name}`);
  }
  return value;
}

export function loadConfig() {
  return {
    port: Number(process.env.PORT ?? 3000),
    jwtSecret: required("JWT_SECRET"),
    adminUser: required("ADMIN_USER"),
    adminPassword: required("ADMIN_PASSWORD"),
    database: {
      host: required("DB_HOST"),
      port: Number(process.env.DB_PORT ?? 5432),
      database: required("DB_NAME"),
      user: required("DB_USER"),
      password: required("DB_PASSWORD"),
    },
  };
}
