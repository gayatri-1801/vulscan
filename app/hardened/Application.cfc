component {
    this.name = "hardened_app";
    this.sessionManagement = true;
    this.sessionTimeout = createTimeSpan(0, 0, 30, 0);

    // Hardened cookie configurations: prevent client-side JavaScript reading (HttpOnly) & prevent CSRF (SameSite)
    this.sessionCookie = {
        httpOnly = true,
        secure = false, // Keep false to allow local HTTP testing, but secure in production
        sameSite = "strict"
    };

    // Configure in-memory H2 database dynamically
    this.datasources = {
        seclab = {
            class = "org.h2.Driver",
            connectionString = "jdbc:h2:mem:hardened_db;DB_CLOSE_DELAY=-1;MODE=MySQL",
            username = "sa",
            password = ""
        }
    };
    this.datasource = "seclab";

    public boolean function onApplicationStart() {
        // Initialize database table structure
        try {
            var qCreate = new query();
            qCreate.setSQL("
                CREATE TABLE IF NOT EXISTS users (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    username VARCHAR(50) NOT NULL,
                    password VARCHAR(50) NOT NULL,
                    email VARCHAR(100)
                )
            ");
            qCreate.execute();

            var qCheck = new query();
            qCheck.setSQL("SELECT COUNT(*) AS cnt FROM users WHERE username = 'admin'");
            var res = qCheck.execute().getResult();
            
            if (res.cnt == 0) {
                var qInsert = new query();
                qInsert.setSQL("INSERT INTO users (username, password, email) VALUES ('admin', 'p@ssword123', 'admin@seclab.local')");
                qInsert.execute();
            }
        } catch (any e) {
            systemOutput("Hardened DB Init Error: " & e.message, true);
        }
        return true;
    }
}
