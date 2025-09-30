-- Script de inicialização do banco de dados
-- Este script é executado automaticamente quando o container MySQL é criado pela primeira vez

-- Configurações de charset e collation para suporte completo a UTF-8
ALTER DATABASE radar_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Criação das tabelas principais do sistema Radar
-- Executado apenas se as tabelas não existirem

-- Tabela de Cursos
CREATE TABLE IF NOT EXISTS courses (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) UNIQUE NOT NULL,
    department VARCHAR(100) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_course_code (code),
    INDEX idx_course_department (department)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabela de Disciplinas
CREATE TABLE IF NOT EXISTS disciplines (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) UNIQUE NOT NULL,
    credits INT NOT NULL DEFAULT 0,
    workload INT NOT NULL DEFAULT 0,
    course_id BIGINT,
    syllabus TEXT,
    objectives TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE,
    INDEX idx_discipline_code (code),
    INDEX idx_discipline_course (course_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Tabela de Pré-requisitos
CREATE TABLE IF NOT EXISTS prerequisites (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    discipline_id BIGINT NOT NULL,
    prerequisite_id BIGINT NOT NULL,
    
    FOREIGN KEY (discipline_id) REFERENCES disciplines(id) ON DELETE CASCADE,
    FOREIGN KEY (prerequisite_id) REFERENCES disciplines(id) ON DELETE CASCADE,
    UNIQUE KEY unique_prerequisite (discipline_id, prerequisite_id),
    INDEX idx_discipline_prereq (discipline_id),
    INDEX idx_prerequisite_disc (prerequisite_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Inserção de dados iniciais de exemplo (opcional)
INSERT IGNORE INTO courses (name, code, department, description) VALUES 
('Ciência da Computação', 'CC', 'Departamento de Computação', 'Curso de graduação em Ciência da Computação'),
('Engenharia de Software', 'ES', 'Departamento de Computação', 'Curso de graduação em Engenharia de Software'),
('Sistemas de Informação', 'SI', 'Departamento de Computação', 'Curso de graduação em Sistemas de Informação');

-- Log de inicialização
INSERT INTO courses (name, code, department, description) 
VALUES ('_SISTEMA_', '_INIT_', '_LOG_', CONCAT('Database initialized at ', NOW()))
ON DUPLICATE KEY UPDATE updated_at = NOW();