-- ============================================================
-- DB_Validacoes - Banco de dados para validacoes
-- 15 tabelas | ~43.000 registros
-- ============================================================

USE master;
GO
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'DB_Validacoes')
BEGIN
    ALTER DATABASE DB_Validacoes SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DB_Validacoes;
END
GO
CREATE DATABASE DB_Validacoes;
GO
USE DB_Validacoes;
GO

-- ============================================================
-- TABELAS
-- ============================================================
CREATE TABLE Categorias (
    id          INT IDENTITY(1,1) PRIMARY KEY,
    nome        VARCHAR(100) NOT NULL,
    descricao   VARCHAR(500),
    ativo       BIT DEFAULT 1,
    criado_em   DATETIME DEFAULT GETDATE()
);

CREATE TABLE Departamentos (
    id          INT IDENTITY(1,1) PRIMARY KEY,
    nome        VARCHAR(100) NOT NULL,
    descricao   VARCHAR(500),
    orcamento   DECIMAL(15,2),
    criado_em   DATETIME DEFAULT GETDATE()
);

CREATE TABLE Transportadoras (
    id          INT IDENTITY(1,1) PRIMARY KEY,
    nome        VARCHAR(100) NOT NULL,
    cnpj        CHAR(18),
    prazo_dias  INT,
    custo_base  DECIMAL(10,2),
    ativo       BIT DEFAULT 1
);

CREATE TABLE Clientes (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    email           VARCHAR(200) UNIQUE,
    cpf             CHAR(14),
    telefone        VARCHAR(20),
    data_nascimento DATE,
    sexo            CHAR(1),
    renda_mensal    DECIMAL(12,2),
    ativo           BIT DEFAULT 1,
    criado_em       DATETIME DEFAULT GETDATE()
);

CREATE TABLE Enderecos (
    id          INT IDENTITY(1,1) PRIMARY KEY,
    cliente_id  INT FOREIGN KEY REFERENCES Clientes(id),
    tipo        VARCHAR(20) DEFAULT 'RESIDENCIAL',
    logradouro  VARCHAR(200),
    numero      VARCHAR(10),
    complemento VARCHAR(100),
    bairro      VARCHAR(100),
    cidade      VARCHAR(100),
    estado      CHAR(2),
    cep         CHAR(9),
    principal   BIT DEFAULT 0
);

CREATE TABLE Funcionarios (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    email           VARCHAR(200) UNIQUE,
    cpf             CHAR(14),
    cargo           VARCHAR(100),
    departamento_id INT FOREIGN KEY REFERENCES Departamentos(id),
    salario         DECIMAL(12,2),
    data_admissao   DATE,
    data_demissao   DATE NULL,
    ativo           BIT DEFAULT 1,
    criado_em       DATETIME DEFAULT GETDATE()
);

CREATE TABLE Fornecedores (
    id                  INT IDENTITY(1,1) PRIMARY KEY,
    nome                VARCHAR(200) NOT NULL,
    cnpj                CHAR(18),
    email               VARCHAR(200),
    telefone            VARCHAR(20),
    cidade              VARCHAR(100),
    estado              CHAR(2),
    prazo_entrega_dias  INT,
    ativo               BIT DEFAULT 1,
    criado_em           DATETIME DEFAULT GETDATE()
);

CREATE TABLE Campanhas (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    descricao       VARCHAR(500),
    data_inicio     DATE,
    data_fim        DATE,
    desconto_pct    DECIMAL(5,2),
    orcamento       DECIMAL(15,2),
    ativo           BIT DEFAULT 1,
    criado_em       DATETIME DEFAULT GETDATE()
);

CREATE TABLE Produtos (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    nome            VARCHAR(200) NOT NULL,
    descricao       VARCHAR(1000),
    sku             VARCHAR(50) UNIQUE,
    categoria_id    INT FOREIGN KEY REFERENCES Categorias(id),
    fornecedor_id   INT FOREIGN KEY REFERENCES Fornecedores(id),
    preco           DECIMAL(12,2),
    custo           DECIMAL(12,2),
    estoque_qtd     INT DEFAULT 0,
    estoque_minimo  INT DEFAULT 5,
    peso_kg         DECIMAL(8,3),
    ativo           BIT DEFAULT 1,
    criado_em       DATETIME DEFAULT GETDATE()
);

CREATE TABLE Pedidos (
    id                  INT IDENTITY(1,1) PRIMARY KEY,
    cliente_id          INT FOREIGN KEY REFERENCES Clientes(id),
    funcionario_id      INT FOREIGN KEY REFERENCES Funcionarios(id),
    transportadora_id   INT FOREIGN KEY REFERENCES Transportadoras(id),
    status              VARCHAR(30) DEFAULT 'PENDENTE',
    data_pedido         DATETIME DEFAULT GETDATE(),
    data_previsao       DATE,
    data_entrega        DATETIME NULL,
    subtotal            DECIMAL(12,2),
    desconto            DECIMAL(12,2) DEFAULT 0,
    frete               DECIMAL(10,2) DEFAULT 0,
    total               DECIMAL(12,2),
    observacoes         VARCHAR(500),
    endereco_entrega_id INT FOREIGN KEY REFERENCES Enderecos(id)
);

CREATE TABLE ItensPedido (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    pedido_id       INT FOREIGN KEY REFERENCES Pedidos(id),
    produto_id      INT FOREIGN KEY REFERENCES Produtos(id),
    quantidade      INT NOT NULL,
    preco_unitario  DECIMAL(12,2),
    desconto_pct    DECIMAL(5,2) DEFAULT 0,
    subtotal        DECIMAL(12,2)
);

CREATE TABLE Pagamentos (
    id                  INT IDENTITY(1,1) PRIMARY KEY,
    pedido_id           INT FOREIGN KEY REFERENCES Pedidos(id),
    forma_pagamento     VARCHAR(30),
    valor               DECIMAL(12,2),
    parcelas            INT DEFAULT 1,
    status              VARCHAR(20) DEFAULT 'PENDENTE',
    data_pagamento      DATETIME NULL,
    codigo_transacao    VARCHAR(100),
    criado_em           DATETIME DEFAULT GETDATE()
);

CREATE TABLE MovimentoEstoque (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    produto_id      INT FOREIGN KEY REFERENCES Produtos(id),
    tipo            VARCHAR(20),
    quantidade      INT,
    saldo_anterior  INT,
    saldo_posterior INT,
    pedido_id       INT NULL FOREIGN KEY REFERENCES Pedidos(id),
    funcionario_id  INT NULL FOREIGN KEY REFERENCES Funcionarios(id),
    data_movimento  DATETIME DEFAULT GETDATE(),
    observacao      VARCHAR(200)
);

CREATE TABLE Avaliacoes (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    produto_id      INT FOREIGN KEY REFERENCES Produtos(id),
    cliente_id      INT FOREIGN KEY REFERENCES Clientes(id),
    pedido_id       INT FOREIGN KEY REFERENCES Pedidos(id),
    nota            TINYINT CHECK (nota BETWEEN 1 AND 5),
    titulo          VARCHAR(200),
    comentario      VARCHAR(1000),
    recomenda       BIT,
    data_avaliacao  DATETIME DEFAULT GETDATE(),
    aprovado        BIT DEFAULT 0
);

CREATE TABLE LogAcessos (
    id              BIGINT IDENTITY(1,1) PRIMARY KEY,
    usuario         VARCHAR(100),
    acao            VARCHAR(50),
    tabela_afetada  VARCHAR(100),
    registro_id     INT,
    data_hora       DATETIME DEFAULT GETDATE(),
    ip              VARCHAR(45),
    sucesso         BIT DEFAULT 1,
    detalhes        VARCHAR(500)
);
GO

-- ============================================================
-- CATEGORIAS (20)
-- ============================================================
INSERT INTO Categorias (nome, descricao) VALUES
('Eletronicos',       'Smartphones, tablets, notebooks e acessorios eletronicos'),
('Informatica',       'Computadores, perifericos e componentes'),
('Eletrodomesticos',  'Geladeiras, fogoes, micro-ondas e lavadoras'),
('Moveis',            'Sofas, camas, mesas e cadeiras'),
('Vestuario',         'Roupas masculinas, femininas e infantis'),
('Calcados',          'Tenis, sapatos, sandalias e botas'),
('Livros',            'Literatura, tecnicos, didaticos e revistas'),
('Esportes',          'Equipamentos e acessorios esportivos'),
('Beleza',            'Cosmeticos, perfumaria e cuidados pessoais'),
('Alimentos',         'Produtos alimenticios, bebidas e suplementos'),
('Ferramentas',       'Ferramentas manuais, eletricas e de medicao'),
('Automotivo',        'Pecas, acessorios e manutencao veicular'),
('Jardim',            'Plantas, vasos e ferramentas de jardinagem'),
('Brinquedos',        'Brinquedos infantis e jogos'),
('Papelaria',         'Material de escritorio e escolar'),
('Saude',             'Suplementos e equipamentos de saude'),
('Joias',             'Aneis, colares, pulseiras e relogios'),
('Optica',            'Oculos de grau, sol e lentes de contato'),
('Animais',           'Alimentos e acessorios para pets'),
('Games',             'Videogames, consoles e jogos digitais');
GO

-- ============================================================
-- DEPARTAMENTOS (15)
-- ============================================================
INSERT INTO Departamentos (nome, descricao, orcamento) VALUES
('Tecnologia da Informacao', 'Infraestrutura, sistemas e suporte',         850000.00),
('Recursos Humanos',         'Recrutamento, treinamento e gestao',          420000.00),
('Financeiro',               'Contabilidade, tesouraria e controladoria',   380000.00),
('Comercial',                'Vendas internas e externas',                 1200000.00),
('Marketing',                'Campanhas, branding e analise de mercado',    650000.00),
('Logistica',                'Armazenagem, transporte e distribuicao',      780000.00),
('Compras',                  'Negociacao com fornecedores',                 290000.00),
('Juridico',                 'Contratos, compliance e assessoria legal',    310000.00),
('Operacoes',                'Processos operacionais e qualidade',          540000.00),
('Atendimento ao Cliente',   'SAC, suporte pos-venda e satisfacao',         360000.00),
('Produto',                  'Desenvolvimento e gestao de produtos',        720000.00),
('Engenharia',               'Desenvolvimento de software e sistemas',      980000.00),
('Administracao',            'Gestao administrativa e facilities',          280000.00),
('Seguranca',                'Seguranca patrimonial e da informacao',       190000.00),
('Diretoria',                'Alta gestao e conselho',                     2500000.00);
GO

-- ============================================================
-- TRANSPORTADORAS (10)
-- ============================================================
INSERT INTO Transportadoras (nome, cnpj, prazo_dias, custo_base) VALUES
('Correios',         '34.028.316/0001-03', 7, 15.90),
('JadLog',           '04.884.082/0001-35', 3, 22.50),
('Loggi',            '19.805.708/0001-57', 2, 28.90),
('Total Express',    '02.722.803/0001-76', 4, 19.80),
('Azul Cargo',       '09.296.295/0001-60', 3, 25.40),
('Braspress',        '48.740.351/0001-65', 5, 17.60),
('TNT',              '61.084.859/0001-05', 2, 35.00),
('DHL',              '33.000.092/0001-06', 1, 45.00),
('Sequoia',          '07.693.396/0001-01', 3, 21.30),
('Rapidao Cometa',   '04.591.756/0001-00', 6, 16.50);
GO

-- ============================================================
-- CLIENTES (1000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 1000
BEGIN
    DECLARE @nome VARCHAR(100) =
        CASE @i % 50
            WHEN  0 THEN 'Ana Silva'          WHEN  1 THEN 'Bruno Santos'
            WHEN  2 THEN 'Carlos Oliveira'    WHEN  3 THEN 'Daniela Costa'
            WHEN  4 THEN 'Eduardo Lima'       WHEN  5 THEN 'Fernanda Souza'
            WHEN  6 THEN 'Gabriel Pereira'    WHEN  7 THEN 'Helena Rodrigues'
            WHEN  8 THEN 'Igor Almeida'       WHEN  9 THEN 'Julia Ferreira'
            WHEN 10 THEN 'Kevin Barbosa'      WHEN 11 THEN 'Larissa Carvalho'
            WHEN 12 THEN 'Marcos Gomes'       WHEN 13 THEN 'Natalia Ribeiro'
            WHEN 14 THEN 'Osvaldo Martins'    WHEN 15 THEN 'Patricia Rocha'
            WHEN 16 THEN 'Quirino Nascimento' WHEN 17 THEN 'Renata Vieira'
            WHEN 18 THEN 'Sergio Monteiro'    WHEN 19 THEN 'Tatiana Azevedo'
            WHEN 20 THEN 'Umberto Cardoso'    WHEN 21 THEN 'Vanessa Teixeira'
            WHEN 22 THEN 'Wagner Moreira'     WHEN 23 THEN 'Ximena Nunes'
            WHEN 24 THEN 'Yuri Cavalcanti'    WHEN 25 THEN 'Zilda Pinto'
            WHEN 26 THEN 'Adriano Mendes'     WHEN 27 THEN 'Beatriz Freitas'
            WHEN 28 THEN 'Caio Ramos'         WHEN 29 THEN 'Diana Campos'
            WHEN 30 THEN 'Elton Cruz'         WHEN 31 THEN 'Fabiana Dias'
            WHEN 32 THEN 'Gustavo Borges'     WHEN 33 THEN 'Heloisa Marques'
            WHEN 34 THEN 'Ivan Correia'       WHEN 35 THEN 'Jaqueline Sousa'
            WHEN 36 THEN 'Leandro Machado'    WHEN 37 THEN 'Mariana Alves'
            WHEN 38 THEN 'Nicolas Cunha'      WHEN 39 THEN 'Olga Pires'
            WHEN 40 THEN 'Paulo Medeiros'     WHEN 41 THEN 'Queila Fonseca'
            WHEN 42 THEN 'Roberto Lopes'      WHEN 43 THEN 'Sandra Torres'
            WHEN 44 THEN 'Thiago Moraes'      WHEN 45 THEN 'Ursula Pacheco'
            WHEN 46 THEN 'Vitor Braga'        WHEN 47 THEN 'Wanessa Fernandes'
            WHEN 48 THEN 'Xavier Guimaraes'   ELSE       'Yara Andrade'
        END;

    INSERT INTO Clientes (nome, email, cpf, telefone, data_nascimento, sexo, renda_mensal, ativo)
    VALUES (
        @nome + ' ' + CAST(@i AS VARCHAR),
        LOWER(REPLACE(@nome,' ','.')) + CAST(@i AS VARCHAR) + '@email.com',
        CAST(100000000 + @i AS VARCHAR) + '-' + RIGHT('00' + CAST(10 + (@i % 89) AS VARCHAR), 2),
        '(' + CAST(11 + (@i % 88) AS VARCHAR) + ') 9' + CAST(1000 + @i AS VARCHAR) + '-' + RIGHT('0000' + CAST((@i * 3) % 9999 AS VARCHAR), 4),
        DATEADD(DAY, -((@i % 15000) + 6570), GETDATE()),
        CASE WHEN @i % 2 = 0 THEN 'F' ELSE 'M' END,
        1500.00 + (@i % 20) * 500.00,
        CASE WHEN @i % 20 = 0 THEN 0 ELSE 1 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- ENDERECOS (1500)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 1500
BEGIN
    DECLARE @logradouro VARCHAR(100) =
        CASE @i % 15
            WHEN  0 THEN 'Rua das Flores'       WHEN  1 THEN 'Av. Brasil'
            WHEN  2 THEN 'Rua Sao Joao'         WHEN  3 THEN 'Av. Paulista'
            WHEN  4 THEN 'Rua 7 de Setembro'    WHEN  5 THEN 'Av. Getulio Vargas'
            WHEN  6 THEN 'Rua XV de Novembro'   WHEN  7 THEN 'Av. Independencia'
            WHEN  8 THEN 'Rua Tiradentes'       WHEN  9 THEN 'Av. Atlantica'
            WHEN 10 THEN 'Rua Marechal Deodoro' WHEN 11 THEN 'Av. Rio Branco'
            WHEN 12 THEN 'Rua da Consolacao'    WHEN 13 THEN 'Av. Beira Mar'
            ELSE         'Rua Augusta'
        END;
    DECLARE @bairro VARCHAR(100) =
        CASE @i % 15
            WHEN  0 THEN 'Centro'         WHEN  1 THEN 'Jardim America'
            WHEN  2 THEN 'Boa Vista'      WHEN  3 THEN 'Santo Andre'
            WHEN  4 THEN 'Vila Nova'      WHEN  5 THEN 'Ipanema'
            WHEN  6 THEN 'Leblon'         WHEN  7 THEN 'Copacabana'
            WHEN  8 THEN 'Lapa'           WHEN  9 THEN 'Moema'
            WHEN 10 THEN 'Pinheiros'      WHEN 11 THEN 'Itaim Bibi'
            WHEN 12 THEN 'Vila Madalena'  WHEN 13 THEN 'Bela Vista'
            ELSE         'Higienopolis'
        END;
    DECLARE @cidade VARCHAR(100);
    DECLARE @estado CHAR(2);
    SELECT @cidade = CASE @i % 20
        WHEN  0 THEN 'Sao Paulo'      WHEN  1 THEN 'Rio de Janeiro'
        WHEN  2 THEN 'Belo Horizonte' WHEN  3 THEN 'Porto Alegre'
        WHEN  4 THEN 'Curitiba'       WHEN  5 THEN 'Salvador'
        WHEN  6 THEN 'Fortaleza'      WHEN  7 THEN 'Manaus'
        WHEN  8 THEN 'Recife'         WHEN  9 THEN 'Goiania'
        WHEN 10 THEN 'Belem'          WHEN 11 THEN 'Florianopolis'
        WHEN 12 THEN 'Maceio'         WHEN 13 THEN 'Natal'
        WHEN 14 THEN 'Campo Grande'   WHEN 15 THEN 'Teresina'
        WHEN 16 THEN 'Joao Pessoa'    WHEN 17 THEN 'Aracaju'
        WHEN 18 THEN 'Macapa'         ELSE       'Cuiaba'
    END,
    @estado = CASE @i % 20
        WHEN  0 THEN 'SP' WHEN  1 THEN 'RJ' WHEN  2 THEN 'MG' WHEN  3 THEN 'RS'
        WHEN  4 THEN 'PR' WHEN  5 THEN 'BA' WHEN  6 THEN 'CE' WHEN  7 THEN 'AM'
        WHEN  8 THEN 'PE' WHEN  9 THEN 'GO' WHEN 10 THEN 'PA' WHEN 11 THEN 'SC'
        WHEN 12 THEN 'AL' WHEN 13 THEN 'RN' WHEN 14 THEN 'MS' WHEN 15 THEN 'PI'
        WHEN 16 THEN 'PB' WHEN 17 THEN 'SE' WHEN 18 THEN 'AP' ELSE       'MT'
    END;

    INSERT INTO Enderecos (cliente_id, tipo, logradouro, numero, bairro, cidade, estado, cep, principal)
    VALUES (
        (@i % 1000) + 1,
        CASE WHEN @i % 3 = 0 THEN 'COMERCIAL' ELSE 'RESIDENCIAL' END,
        @logradouro,
        CAST((@i % 9000) + 1 AS VARCHAR),
        @bairro, @cidade, @estado,
        RIGHT('00000' + CAST(10000 + @i AS VARCHAR), 5) + '-' + RIGHT('000' + CAST(100 + (@i % 900) AS VARCHAR), 3),
        CASE WHEN @i % 3 = 0 THEN 0 ELSE 1 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- FUNCIONARIOS (150)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 150
BEGIN
    DECLARE @fnome VARCHAR(100) =
        CASE @i % 30
            WHEN  0 THEN 'Ricardo Albuquerque' WHEN  1 THEN 'Camila Novaes'
            WHEN  2 THEN 'Felipe Drumond'      WHEN  3 THEN 'Amanda Lustosa'
            WHEN  4 THEN 'Rodrigo Bentes'      WHEN  5 THEN 'Priscila Vasconcelos'
            WHEN  6 THEN 'Davi Figueiredo'     WHEN  7 THEN 'Leticia Sampaio'
            WHEN  8 THEN 'Matheus Fontes'      WHEN  9 THEN 'Carolina Mello'
            WHEN 10 THEN 'Alexandre Bezerra'   WHEN 11 THEN 'Isabela Tavares'
            WHEN 12 THEN 'Leonardo Queiroz'    WHEN 13 THEN 'Aline Aragao'
            WHEN 14 THEN 'Henrique Castelo'    WHEN 15 THEN 'Monique Siqueira'
            WHEN 16 THEN 'Rafael Abreu'        WHEN 17 THEN 'Viviane Coutinho'
            WHEN 18 THEN 'Guilherme Pessoa'    WHEN 19 THEN 'Luana Maciel'
            WHEN 20 THEN 'Thales Barros'       WHEN 21 THEN 'Rebeca Dutra'
            WHEN 22 THEN 'Caique Monteiro'     WHEN 23 THEN 'Nathalia Furtado'
            WHEN 24 THEN 'Samuel Leite'        WHEN 25 THEN 'Debora Silveira'
            WHEN 26 THEN 'Joao Victor Prado'   WHEN 27 THEN 'Suelen Miranda'
            WHEN 28 THEN 'Pedro Henrique Costa' ELSE      'Flavia Dourado'
        END;
    DECLARE @cargo VARCHAR(100) =
        CASE @i % 20
            WHEN  0 THEN 'Analista de TI'          WHEN  1 THEN 'Desenvolvedor Senior'
            WHEN  2 THEN 'Gerente Comercial'        WHEN  3 THEN 'Analista Financeiro'
            WHEN  4 THEN 'Coord. de Marketing'      WHEN  5 THEN 'Supervisor de Logistica'
            WHEN  6 THEN 'Analista de RH'           WHEN  7 THEN 'Consultor Juridico'
            WHEN  8 THEN 'Gerente de Produto'       WHEN  9 THEN 'Analista de Dados'
            WHEN 10 THEN 'Desenvolvedor Junior'     WHEN 11 THEN 'Designer UX'
            WHEN 12 THEN 'Especialista em SEO'      WHEN 13 THEN 'Analista de Suporte'
            WHEN 14 THEN 'Gerente de Operacoes'     WHEN 15 THEN 'Diretor Comercial'
            WHEN 16 THEN 'CTO'                      WHEN 17 THEN 'CFO'
            WHEN 18 THEN 'CEO'                      ELSE       'COO'
        END;

    INSERT INTO Funcionarios (nome, email, cpf, cargo, departamento_id, salario, data_admissao, ativo)
    VALUES (
        @fnome + ' ' + CAST(@i AS VARCHAR),
        LOWER(REPLACE(@fnome,' ','.')) + CAST(@i AS VARCHAR) + '@empresa.com',
        CAST(200000000 + @i AS VARCHAR) + '-' + RIGHT('00' + CAST(10 + (@i % 89) AS VARCHAR), 2),
        @cargo,
        (@i % 15) + 1,
        2500.00 + (@i % 50) * 300.00,
        DATEADD(DAY, -((@i % 3650) + 30), GETDATE()),
        CASE WHEN @i % 15 = 0 THEN 0 ELSE 1 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- FORNECEDORES (80)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 80
BEGIN
    DECLARE @fnomenome VARCHAR(150) =
        CASE @i % 20
            WHEN  0 THEN 'Tech Imports Ltda'       WHEN  1 THEN 'Global Supply Co.'
            WHEN  2 THEN 'Brasil Distribuidora'    WHEN  3 THEN 'Mega Atacado SA'
            WHEN  4 THEN 'Alpha Fornecimentos'     WHEN  5 THEN 'Beta Comercial'
            WHEN  6 THEN 'Gamma Suprimentos'       WHEN  7 THEN 'Delta Industrial'
            WHEN  8 THEN 'Epsilon Logistica'       WHEN  9 THEN 'Zeta Comercio'
            WHEN 10 THEN 'Eta Distribucao'         WHEN 11 THEN 'Theta Importacoes'
            WHEN 12 THEN 'Iota Atacadista'         WHEN 13 THEN 'Kappa Negocios'
            WHEN 14 THEN 'Lambda Comercial'        WHEN 15 THEN 'Mu Fornecedora'
            WHEN 16 THEN 'Nu Distribuidora'        WHEN 17 THEN 'Xi Suprimentos'
            WHEN 18 THEN 'Omicron Industria'       ELSE       'Pi Comercio'
        END;
    DECLARE @fcidade VARCHAR(100); DECLARE @festado CHAR(2);
    SELECT @fcidade = CASE @i % 10
        WHEN 0 THEN 'Sao Paulo'      WHEN 1 THEN 'Rio de Janeiro'
        WHEN 2 THEN 'Belo Horizonte' WHEN 3 THEN 'Porto Alegre'
        WHEN 4 THEN 'Curitiba'       WHEN 5 THEN 'Salvador'
        WHEN 6 THEN 'Fortaleza'      WHEN 7 THEN 'Manaus'
        WHEN 8 THEN 'Recife'         ELSE       'Goiania'
    END,
    @festado = CASE @i % 10
        WHEN 0 THEN 'SP' WHEN 1 THEN 'RJ' WHEN 2 THEN 'MG' WHEN 3 THEN 'RS'
        WHEN 4 THEN 'PR' WHEN 5 THEN 'BA' WHEN 6 THEN 'CE' WHEN 7 THEN 'AM'
        WHEN 8 THEN 'PE' ELSE 'GO'
    END;

    INSERT INTO Fornecedores (nome, cnpj, email, telefone, cidade, estado, prazo_entrega_dias, ativo)
    VALUES (
        @fnomenome + ' ' + CAST(@i AS VARCHAR),
        RIGHT('00000000' + CAST(10000000 + @i AS VARCHAR), 8) + '/0001-' + RIGHT('00' + CAST(10 + (@i % 89) AS VARCHAR), 2),
        'contato' + CAST(@i AS VARCHAR) + '@fornecedor.com',
        '(' + CAST(11 + (@i % 88) AS VARCHAR) + ') ' + CAST(3000 + @i AS VARCHAR) + '-' + RIGHT('0000' + CAST((@i * 2) % 9999 AS VARCHAR), 4),
        @fcidade, @festado,
        (@i % 15) + 1,
        CASE WHEN @i % 10 = 0 THEN 0 ELSE 1 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- CAMPANHAS (30)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 30
BEGIN
    DECLARE @cnome VARCHAR(100) =
        CASE @i % 15
            WHEN  0 THEN 'Black Friday'          WHEN  1 THEN 'Cyber Monday'
            WHEN  2 THEN 'Natal'                 WHEN  3 THEN 'Ano Novo'
            WHEN  4 THEN 'Dia das Maes'          WHEN  5 THEN 'Dia dos Pais'
            WHEN  6 THEN 'Dia dos Namorados'     WHEN  7 THEN 'Volta as Aulas'
            WHEN  8 THEN 'Liquidacao de Verao'   WHEN  9 THEN 'Liquidacao de Inverno'
            WHEN 10 THEN 'Semana do Consumidor'  WHEN 11 THEN 'Dia do Cliente'
            WHEN 12 THEN 'Promocao Relampago'    WHEN 13 THEN 'Frete Gratis Weekend'
            ELSE         'Super Ofertas'
        END;

    INSERT INTO Campanhas (nome, descricao, data_inicio, data_fim, desconto_pct, orcamento, ativo)
    VALUES (
        @cnome + ' ' + CAST(2023 + (@i % 3) AS VARCHAR),
        'Campanha promocional: ' + @cnome,
        DATEADD(DAY, -(@i * 30), GETDATE()),
        DATEADD(DAY, -(@i * 30) + 7, GETDATE()),
        5.00 + (@i % 40),
        10000.00 * ((@i % 10) + 1),
        CASE WHEN @i % 5 = 0 THEN 1 ELSE 0 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- PRODUTOS (400)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 400
BEGIN
    DECLARE @pnome VARCHAR(150) =
        CASE @i % 30
            WHEN  0 THEN 'Smartphone Galaxy'    WHEN  1 THEN 'Notebook Pro'
            WHEN  2 THEN 'Smart TV'             WHEN  3 THEN 'Geladeira Frost Free'
            WHEN  4 THEN 'Lavadora de Roupas'   WHEN  5 THEN 'Tenis Running'
            WHEN  6 THEN 'Vestido Floral'       WHEN  7 THEN 'Sofa 3 Lugares'
            WHEN  8 THEN 'Livro de Programacao' WHEN  9 THEN 'Bicicleta MTB'
            WHEN 10 THEN 'Perfume Importado'    WHEN 11 THEN 'Arroz Integral'
            WHEN 12 THEN 'Furadeira Eletrica'   WHEN 13 THEN 'Filtro de Oleo'
            WHEN 14 THEN 'Racao Premium'        WHEN 15 THEN 'Oculos de Sol'
            WHEN 16 THEN 'Pulseira de Ouro'     WHEN 17 THEN 'Console de Videogame'
            WHEN 18 THEN 'Kit Escritorio'       WHEN 19 THEN 'Suplemento Whey'
            WHEN 20 THEN 'Mouse Gamer'          WHEN 21 THEN 'Teclado Mecanico'
            WHEN 22 THEN 'Monitor 4K'           WHEN 23 THEN 'Headphone Bluetooth'
            WHEN 24 THEN 'Webcam HD'            WHEN 25 THEN 'Camera DSLR'
            WHEN 26 THEN 'Impressora Laser'     WHEN 27 THEN 'Roteador Wi-Fi'
            WHEN 28 THEN 'HD Externo'           ELSE       'Memoria RAM'
        END;
    DECLARE @ppreco DECIMAL(12,2) = 29.90 + (@i % 500) * 10.00;

    INSERT INTO Produtos (nome, descricao, sku, categoria_id, fornecedor_id, preco, custo, estoque_qtd, estoque_minimo, peso_kg, ativo)
    VALUES (
        @pnome + ' Modelo ' + CAST(@i AS VARCHAR),
        'Produto de alta qualidade: ' + @pnome + '. Modelo ' + CAST(@i AS VARCHAR) + '. Garantia de 12 meses.',
        'SKU-' + RIGHT('000000' + CAST(@i AS VARCHAR), 6),
        (@i % 20) + 1,
        (@i % 80) + 1,
        @ppreco,
        @ppreco * 0.60,
        (@i % 200) + 10,
        5 + (@i % 20),
        0.100 + (@i % 50) * 0.200,
        CASE WHEN @i % 25 = 0 THEN 0 ELSE 1 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- PEDIDOS (3000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 3000
BEGIN
    DECLARE @pstatus VARCHAR(30) =
        CASE @i % 7
            WHEN 0 THEN 'PENDENTE'   WHEN 1 THEN 'CONFIRMADO'
            WHEN 2 THEN 'SEPARANDO'  WHEN 3 THEN 'DESPACHADO'
            WHEN 4 THEN 'ENTREGUE'   WHEN 5 THEN 'CANCELADO'
            ELSE       'DEVOLVIDO'
        END;
    DECLARE @pdata   DATETIME       = DATEADD(DAY, -(@i % 730), GETDATE());
    DECLARE @psub    DECIMAL(12,2)  = 50.00 + (@i % 1000) * 10.00;
    DECLARE @pdesc   DECIMAL(12,2)  = @psub * ((@i % 20) * 0.01);
    DECLARE @pfrete  DECIMAL(10,2)  = 10.00 + (@i % 50);

    INSERT INTO Pedidos (cliente_id, funcionario_id, transportadora_id, status, data_pedido, data_previsao, data_entrega, subtotal, desconto, frete, total, endereco_entrega_id)
    VALUES (
        (@i % 1000) + 1,
        (@i % 150) + 1,
        (@i % 10)  + 1,
        @pstatus,
        @pdata,
        DATEADD(DAY, (@i % 7) + 2, @pdata),
        CASE WHEN @pstatus = 'ENTREGUE' THEN DATEADD(DAY, (@i % 5) + 1, @pdata) ELSE NULL END,
        @psub,
        @pdesc,
        @pfrete,
        @psub - @pdesc + @pfrete,
        (@i % 1500) + 1
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- ITENS DO PEDIDO (8000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 8000
BEGIN
    DECLARE @ipreco  DECIMAL(12,2) = 29.90 + (@i % 500) * 10.00;
    DECLARE @iqtd    INT           = (@i % 10) + 1;
    DECLARE @idpct   DECIMAL(5,2)  = (@i % 30) * 1.00;

    INSERT INTO ItensPedido (pedido_id, produto_id, quantidade, preco_unitario, desconto_pct, subtotal)
    VALUES (
        (@i % 3000) + 1,
        (@i % 400)  + 1,
        @iqtd,
        @ipreco,
        @idpct,
        @ipreco * @iqtd * (1 - @idpct / 100.0)
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- PAGAMENTOS (3000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 3000
BEGIN
    DECLARE @pforma  VARCHAR(30) =
        CASE @i % 5
            WHEN 0 THEN 'CARTAO_CREDITO' WHEN 1 THEN 'CARTAO_DEBITO'
            WHEN 2 THEN 'PIX'            WHEN 3 THEN 'BOLETO'
            ELSE       'TRANSFERENCIA'
        END;
    DECLARE @ppstatus VARCHAR(20) =
        CASE @i % 4
            WHEN 0 THEN 'APROVADO' WHEN 1 THEN 'PENDENTE'
            WHEN 2 THEN 'RECUSADO' ELSE       'ESTORNADO'
        END;

    INSERT INTO Pagamentos (pedido_id, forma_pagamento, valor, parcelas, status, data_pagamento, codigo_transacao)
    VALUES (
        @i,
        @pforma,
        100.00 + (@i % 1000) * 10.00,
        CASE @pforma WHEN 'CARTAO_CREDITO' THEN (@i % 12) + 1 ELSE 1 END,
        @ppstatus,
        CASE WHEN @ppstatus = 'APROVADO' THEN DATEADD(HOUR, @i % 720, DATEADD(DAY, -(@i % 730), GETDATE())) ELSE NULL END,
        'TXN-' + RIGHT('0000000000' + CAST(ABS(@i * 98765) AS VARCHAR), 10)
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- MOVIMENTO ESTOQUE (5000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 5000
BEGIN
    DECLARE @mtipo      VARCHAR(20) = CASE @i % 3 WHEN 0 THEN 'SAIDA' WHEN 1 THEN 'ENTRADA' ELSE 'AJUSTE' END;
    DECLARE @mqtd       INT         = (@i % 50) + 1;
    DECLARE @msant      INT         = (@i % 200) + 10;
    DECLARE @mspos      INT         = CASE @mtipo WHEN 'ENTRADA' THEN @msant + @mqtd WHEN 'SAIDA' THEN @msant - @mqtd ELSE @msant END;

    INSERT INTO MovimentoEstoque (produto_id, tipo, quantidade, saldo_anterior, saldo_posterior, pedido_id, funcionario_id, data_movimento)
    VALUES (
        (@i % 400) + 1,
        @mtipo,
        @mqtd,
        @msant,
        @mspos,
        CASE WHEN @mtipo = 'SAIDA' THEN (@i % 3000) + 1 ELSE NULL END,
        (@i % 150) + 1,
        DATEADD(DAY, -(@i % 365), GETDATE())
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- AVALIACOES (2000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 2000
BEGIN
    DECLARE @atitulo VARCHAR(150) =
        CASE @i % 10
            WHEN 0 THEN 'Produto excelente!'          WHEN 1 THEN 'Muito bom, recomendo'
            WHEN 2 THEN 'Entrega rapida'              WHEN 3 THEN 'Qualidade otima'
            WHEN 4 THEN 'Valeu cada centavo'          WHEN 5 THEN 'Produto ruim'
            WHEN 6 THEN 'Entrega atrasou'             WHEN 7 THEN 'Qualidade inferior'
            WHEN 8 THEN 'Custo-beneficio bom'         ELSE       'Superou expectativas'
        END;
    DECLARE @acoment VARCHAR(500) =
        CASE @i % 5
            WHEN 0 THEN 'Produto chegou dentro do prazo e em perfeitas condicoes. Muito satisfeito!'
            WHEN 1 THEN 'A qualidade e exatamente como descrito. Recomendo a todos.'
            WHEN 2 THEN 'Entrega super rapida. Produto de otima qualidade. Voltarei a comprar.'
            WHEN 3 THEN 'Produto bom mas embalagem deixou a desejar. No geral, satisfeito.'
            ELSE       'Melhor compra que fiz. Produto de altissima qualidade.'
        END;

    INSERT INTO Avaliacoes (produto_id, cliente_id, pedido_id, nota, titulo, comentario, recomenda, data_avaliacao, aprovado)
    VALUES (
        (@i % 400)  + 1,
        (@i % 1000) + 1,
        (@i % 3000) + 1,
        CAST((@i % 5) + 1 AS TINYINT),
        @atitulo,
        @acoment,
        CASE WHEN (@i % 5) + 1 >= 3 THEN 1 ELSE 0 END,
        DATEADD(DAY, -(@i % 365), GETDATE()),
        CASE WHEN @i % 3 = 0 THEN 1 ELSE 0 END
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- LOG ACESSOS (10000)
-- ============================================================
DECLARE @i INT = 1;
WHILE @i <= 10000
BEGIN
    DECLARE @lacao VARCHAR(50) =
        CASE @i % 10
            WHEN 0 THEN 'LOGIN'   WHEN 1 THEN 'LOGOUT'  WHEN 2 THEN 'SELECT'
            WHEN 3 THEN 'INSERT'  WHEN 4 THEN 'UPDATE'  WHEN 5 THEN 'DELETE'
            WHEN 6 THEN 'EXPORT'  WHEN 7 THEN 'IMPORT'  WHEN 8 THEN 'BACKUP'
            ELSE       'RESTORE'
        END;
    DECLARE @ltabela VARCHAR(100) =
        CASE @i % 10
            WHEN 0 THEN 'Clientes'   WHEN 1 THEN 'Produtos'    WHEN 2 THEN 'Pedidos'
            WHEN 3 THEN 'Pagamentos' WHEN 4 THEN 'Funcionarios' WHEN 5 THEN 'Fornecedores'
            WHEN 6 THEN 'Estoque'    WHEN 7 THEN 'Categorias'  WHEN 8 THEN 'Avaliacoes'
            ELSE       'Campanhas'
        END;
    DECLARE @lusuario VARCHAR(100) =
        CASE @i % 10
            WHEN 0 THEN 'admin'       WHEN 1 THEN 'operador01'  WHEN 2 THEN 'operador02'
            WHEN 3 THEN 'gerente'     WHEN 4 THEN 'supervisor'  WHEN 5 THEN 'analista01'
            WHEN 6 THEN 'analista02'  WHEN 7 THEN 'consulta'    WHEN 8 THEN 'desenvolvedor'
            ELSE       'suporte'
        END;

    INSERT INTO LogAcessos (usuario, acao, tabela_afetada, registro_id, data_hora, ip, sucesso, detalhes)
    VALUES (
        @lusuario,
        @lacao,
        @ltabela,
        (@i % 1000) + 1,
        DATEADD(MINUTE, -(@i * 15 % 525600), GETDATE()),
        '192.168.' + CAST((@i % 254) + 1 AS VARCHAR) + '.' + CAST((@i % 253) + 1 AS VARCHAR),
        CASE WHEN @i % 20 = 0 THEN 0 ELSE 1 END,
        @lacao + ' em ' + @ltabela + ' pelo usuario ' + @lusuario
    );
    SET @i = @i + 1;
END;
GO

-- ============================================================
-- RESUMO FINAL
-- ============================================================
SELECT
    t.name AS tabela,
    p.rows AS total_registros
FROM sys.tables t
JOIN sys.partitions p ON t.object_id = p.object_id AND p.index_id IN (0,1)
ORDER BY p.rows DESC;
GO

PRINT '============================================================';
PRINT 'DB_Validacoes criado e populado com sucesso!';
PRINT '15 tabelas | ~43.000 registros';
PRINT '============================================================';
GO
